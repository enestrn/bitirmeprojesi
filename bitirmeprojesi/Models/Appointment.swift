// Models/Appointment.swift
import FirebaseFirestore

struct Appointment: Codable, Identifiable {
    @DocumentID var id: String?

    let customerId: String
    let plumberId: String
    let customerName: String
    let plumberName: String
    var customerProfileImageUrl: String?
    var plumberProfileImageUrl: String?
    
    var serviceType: String?
    let problemDescription: String
    var address: Address

    let requestedDateTime: Timestamp
    var confirmedDateTime: Timestamp?
    
    var status: AppointmentStatus
    var estimatedPrice: Double?      // Tesisatçının belirlediği veya anlaşılan fiyat
    var priceCurrency: String?       // Varsayılan "TRY" olabilir

    var isPaymentConfirmedByCustomer: Bool? // Müşteri ödemeyi onayladı mı?
    var paymentConfirmedAt: Timestamp?      // Müşterinin ödemeyi onayladığı zaman

    let createdAt: Timestamp
    var updatedAt: Timestamp?

    var cancellationReason: String?
    var customerNotes: String?
    var plumberNotes: String?

    // MARK: - Computed Properties
    var isPast: Bool {
        let relevantDate = confirmedDateTime?.dateValue() ?? requestedDateTime.dateValue()
        return relevantDate < Date() && (status == .completed || status == .cancelledByCustomer || status == .cancelledByPlumber)
    }

    // MARK: - Initializers
    init(id: String? = nil,
         customerId: String,
         plumberId: String,
         customerName: String,
         plumberName: String,
         customerProfileImageUrl: String? = nil,
         plumberProfileImageUrl: String? = nil,
         serviceType: String? = nil,
         problemDescription: String,
         address: Address,
         requestedDateTime: Timestamp,
         confirmedDateTime: Timestamp? = nil,
         status: AppointmentStatus = .pending,
         estimatedPrice: Double? = nil,
         priceCurrency: String? = "TRY",
         isPaymentConfirmedByCustomer: Bool? = false, // Varsayılan false
         paymentConfirmedAt: Timestamp? = nil,
         createdAt: Timestamp = Timestamp(date: Date()),
         updatedAt: Timestamp? = nil, // Başlangıçta nil veya createdAt ile aynı olabilir
         cancellationReason: String? = nil,
         customerNotes: String? = nil,
         plumberNotes: String? = nil) {
        
        self.id = id
        self.customerId = customerId
        self.plumberId = plumberId
        self.customerName = customerName
        self.plumberName = plumberName
        self.customerProfileImageUrl = customerProfileImageUrl
        self.plumberProfileImageUrl = plumberProfileImageUrl
        self.serviceType = serviceType
        self.problemDescription = problemDescription
        self.address = address
        self.requestedDateTime = requestedDateTime
        self.confirmedDateTime = confirmedDateTime
        self.status = status
        self.estimatedPrice = estimatedPrice
        self.priceCurrency = priceCurrency
        self.isPaymentConfirmedByCustomer = isPaymentConfirmedByCustomer
        self.paymentConfirmedAt = paymentConfirmedAt
        self.createdAt = createdAt
        self.updatedAt = updatedAt ?? createdAt // Eğer updatedAt nil ise createdAt'i ata
        self.cancellationReason = cancellationReason
        self.customerNotes = customerNotes
        self.plumberNotes = plumberNotes
    }

    // Boş (default) initializer (Preview'lar ve bazı senaryolar için)
    init() {
        self.id = nil
        self.customerId = ""
        self.plumberId = ""
        self.customerName = ""
        self.plumberName = ""
        self.customerProfileImageUrl = nil
        self.plumberProfileImageUrl = nil
        self.serviceType = nil
        self.problemDescription = ""
        self.address = Address() // Address'in de boş bir init'i olmalı
        self.requestedDateTime = Timestamp(date: Date())
        self.confirmedDateTime = nil
        self.status = .pending
        self.estimatedPrice = nil
        self.priceCurrency = "TRY"
        self.isPaymentConfirmedByCustomer = false
        self.paymentConfirmedAt = nil
        self.createdAt = Timestamp(date: Date())
        self.updatedAt = Timestamp(date: Date())
        self.cancellationReason = nil
        self.customerNotes = nil
        self.plumberNotes = nil
    }
}

