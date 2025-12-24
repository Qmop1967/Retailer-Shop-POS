import Foundation

// MARK: - Zoho Books Service
/// Handles all Zoho Books API operations
/// Manages customers, invoices, payments, and credit notes
final class ZohoBooksService {
    static let shared = ZohoBooksService()

    private let authService = ZohoAuthService.shared
    private let baseUrl = ZohoConfig.booksBaseUrl
    private let organizationId = ZohoConfig.organizationId

    private init() {}

    // MARK: - Generic API Request
    private func makeRequest<T: Decodable>(
        endpoint: String,
        method: String = "GET",
        queryParams: [String: String]? = nil,
        body: [String: Any]? = nil
    ) async throws -> T {
        let token = try await authService.getValidAccessToken()

        var urlString = "\(baseUrl)\(endpoint)?organization_id=\(organizationId)"

        if let params = queryParams {
            for (key, value) in params {
                urlString += "&\(key)=\(value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? value)"
            }
        }

        guard let url = URL(string: urlString) else {
            throw ZohoError.apiError(code: -1, message: "Invalid URL")
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("Zoho-oauthtoken \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        if let body = body {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw ZohoError.networkError(NSError(domain: "", code: -1))
        }

        switch httpResponse.statusCode {
        case 200...299:
            do {
                return try JSONDecoder().decode(T.self, from: data)
            } catch {
                print("Decoding error: \(error)")
                throw ZohoError.decodingError(error)
            }
        case 401:
            throw ZohoError.unauthorized
        case 429:
            throw ZohoError.rateLimited
        case 500...599:
            throw ZohoError.serverError
        default:
            if let errorJson = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let message = errorJson["message"] as? String {
                throw ZohoError.apiError(code: httpResponse.statusCode, message: message)
            }
            throw ZohoError.apiError(code: httpResponse.statusCode, message: "Unknown error")
        }
    }

    // MARK: - Fetch All Contacts (Customers)
    func fetchAllCustomers(page: Int = 1, perPage: Int = 200) async throws -> [Customer] {
        let response: ZohoContactsResponse = try await makeRequest(
            endpoint: "/contacts",
            queryParams: [
                "page": String(page),
                "per_page": String(perPage),
                "contact_type": "customer",
                "status": "active"
            ]
        )

        return response.contacts.map { contact in
            Customer(
                id: contact.contactId,
                name: contact.contactName,
                phone: contact.phone ?? contact.mobile,
                email: contact.email,
                address: formatAddress(contact),
                creditLimit: Decimal(contact.creditLimit ?? 0),
                creditBalance: Decimal(contact.outstandingReceivableAmount ?? 0),
                isActive: contact.status == "active",
                notes: contact.notes,
                lastSynced: Date()
            )
        }
    }

    // MARK: - Fetch Customer by ID
    func fetchCustomer(contactId: String) async throws -> Customer {
        let response: ZohoContactDetailResponse = try await makeRequest(
            endpoint: "/contacts/\(contactId)"
        )

        let contact = response.contact
        return Customer(
            id: contact.contactId,
            name: contact.contactName,
            phone: contact.phone ?? contact.mobile,
            email: contact.email,
            address: formatAddress(contact),
            creditLimit: Decimal(contact.creditLimit ?? 0),
            creditBalance: Decimal(contact.outstandingReceivableAmount ?? 0),
            isActive: contact.status == "active",
            notes: contact.notes,
            lastSynced: Date()
        )
    }

    // MARK: - Create Invoice
    /// Creates a new invoice in Zoho Books for a POS sale
    func createInvoice(sale: Sale) async throws -> String {
        let lineItems: [[String: Any]] = sale.items.map { item in
            var lineItem: [String: Any] = [
                "item_id": item.productId,
                "name": item.productName,
                "quantity": item.quantity,
                "rate": NSDecimalNumber(decimal: item.unitPrice).doubleValue
            ]

            if item.discountAmount > 0 {
                if item.discountType == .percentage {
                    lineItem["discount"] = "\(item.discountAmount)%"
                } else {
                    lineItem["discount"] = NSDecimalNumber(decimal: item.discountAmount).doubleValue
                }
            }

            return lineItem
        }

        var invoiceData: [String: Any] = [
            "customer_id": sale.customerId,
            "line_items": lineItems,
            "is_inclusive_tax": false,
            "place_of_supply": "IQ", // Iraq
            "reference_number": sale.id.uuidString,
            "notes": "POS Sale - \(sale.salespersonName)"
        ]

        // Add invoice-level discount
        if sale.discountAmount > 0 {
            if sale.discountType == .percentage {
                invoiceData["discount"] = NSDecimalNumber(decimal: sale.discountAmount).doubleValue
                invoiceData["discount_type"] = "entity_level"
                invoiceData["is_discount_before_tax"] = true
            } else {
                invoiceData["adjustment"] = -NSDecimalNumber(decimal: sale.discountAmount).doubleValue
                invoiceData["adjustment_description"] = "خصم"
            }
        }

        // Set payment terms based on payment method
        if sale.paymentMethod == .cash {
            invoiceData["payment_terms"] = 0
            invoiceData["payment_terms_label"] = "Due on Receipt"
        } else {
            invoiceData["payment_terms"] = 30 // Credit terms
            invoiceData["payment_terms_label"] = "Net 30"
        }

        let response: ZohoInvoiceCreateResponse = try await makeRequest(
            endpoint: "/invoices",
            method: "POST",
            body: ["invoice": invoiceData]
        )

        // If cash payment, record the payment
        if sale.paymentMethod == .cash {
            try await recordPayment(
                invoiceId: response.invoice.invoiceId,
                amount: sale.total,
                customerId: sale.customerId
            )
        }

        return response.invoice.invoiceId
    }

    // MARK: - Record Payment
    /// Records a payment against an invoice or as a customer payment
    func recordPayment(
        invoiceId: String? = nil,
        amount: Decimal,
        customerId: String,
        notes: String? = nil
    ) async throws -> String {
        var paymentData: [String: Any] = [
            "customer_id": customerId,
            "payment_mode": "Cash",
            "amount": NSDecimalNumber(decimal: amount).doubleValue,
            "date": ISO8601DateFormatter().string(from: Date())
        ]

        if let invoiceId = invoiceId {
            paymentData["invoices"] = [
                ["invoice_id": invoiceId, "amount_applied": NSDecimalNumber(decimal: amount).doubleValue]
            ]
        }

        if let notes = notes {
            paymentData["notes"] = notes
        }

        let response: ZohoPaymentCreateResponse = try await makeRequest(
            endpoint: "/customerpayments",
            method: "POST",
            body: ["payment": paymentData]
        )

        return response.payment.paymentId
    }

    // MARK: - Create Credit Note (Refund)
    /// Creates a credit note in Zoho Books for a return/refund
    func createCreditNote(refund: Refund) async throws -> String {
        let lineItems: [[String: Any]] = refund.items.map { item in
            [
                "item_id": item.productId,
                "name": item.productName,
                "quantity": item.quantity,
                "rate": NSDecimalNumber(decimal: item.refundAmount / Decimal(item.quantity)).doubleValue
            ]
        }

        let creditNoteData: [String: Any] = [
            "customer_id": refund.customerId,
            "line_items": lineItems,
            "reference_number": refund.id.uuidString,
            "notes": refund.reason ?? "POS Return"
        ]

        let response: ZohoCreditNoteCreateResponse = try await makeRequest(
            endpoint: "/creditnotes",
            method: "POST",
            body: ["creditnote": creditNoteData]
        )

        return response.creditNote.creditNoteId
    }

    // MARK: - Get Customer Outstanding Balance
    func getCustomerBalance(customerId: String) async throws -> Decimal {
        let customer = try await fetchCustomer(contactId: customerId)
        return customer.creditBalance
    }

    // MARK: - Helper: Format Address
    private func formatAddress(_ contact: ZohoContact) -> String? {
        guard let billingAddress = contact.billingAddress else { return nil }

        var parts: [String] = []
        if let street = billingAddress.address { parts.append(street) }
        if let city = billingAddress.city { parts.append(city) }
        if let state = billingAddress.state { parts.append(state) }

        return parts.isEmpty ? nil : parts.joined(separator: ", ")
    }
}

// MARK: - Zoho Books API Models

struct ZohoContactsResponse: Decodable {
    let code: Int
    let message: String
    let contacts: [ZohoContact]
}

struct ZohoContactDetailResponse: Decodable {
    let code: Int
    let message: String
    let contact: ZohoContact
}

struct ZohoContact: Decodable {
    let contactId: String
    let contactName: String
    let companyName: String?
    let email: String?
    let phone: String?
    let mobile: String?
    let status: String
    let creditLimit: Double?
    let outstandingReceivableAmount: Double?
    let unusedCreditsReceivableAmount: Double?
    let notes: String?
    let billingAddress: ZohoAddress?

    enum CodingKeys: String, CodingKey {
        case contactId = "contact_id"
        case contactName = "contact_name"
        case companyName = "company_name"
        case email
        case phone
        case mobile
        case status
        case creditLimit = "credit_limit"
        case outstandingReceivableAmount = "outstanding_receivable_amount"
        case unusedCreditsReceivableAmount = "unused_credits_receivable_amount"
        case notes
        case billingAddress = "billing_address"
    }
}

struct ZohoAddress: Decodable {
    let address: String?
    let city: String?
    let state: String?
    let zip: String?
    let country: String?
}

struct ZohoInvoiceCreateResponse: Decodable {
    let code: Int
    let message: String
    let invoice: ZohoInvoice
}

struct ZohoInvoice: Decodable {
    let invoiceId: String
    let invoiceNumber: String
    let status: String
    let total: Double

    enum CodingKeys: String, CodingKey {
        case invoiceId = "invoice_id"
        case invoiceNumber = "invoice_number"
        case status
        case total
    }
}

struct ZohoPaymentCreateResponse: Decodable {
    let code: Int
    let message: String
    let payment: ZohoPayment
}

struct ZohoPayment: Decodable {
    let paymentId: String
    let paymentNumber: String
    let amount: Double

    enum CodingKeys: String, CodingKey {
        case paymentId = "payment_id"
        case paymentNumber = "payment_number"
        case amount
    }
}

struct ZohoCreditNoteCreateResponse: Decodable {
    let code: Int
    let message: String
    let creditNote: ZohoCreditNote

    enum CodingKeys: String, CodingKey {
        case code
        case message
        case creditNote = "creditnote"
    }
}

struct ZohoCreditNote: Decodable {
    let creditNoteId: String
    let creditNoteNumber: String
    let status: String
    let total: Double

    enum CodingKeys: String, CodingKey {
        case creditNoteId = "creditnote_id"
        case creditNoteNumber = "creditnote_number"
        case status
        case total
    }
}
