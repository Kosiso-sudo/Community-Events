;; COMMUNITY EVENT MANAGEMENT SMART CONTRACT
;;
;; A decentralized platform for transparent community event coordination that enables
;; autonomous event creation, streamlined participant management, automated payment
;; processing, and real-time capacity monitoring. Built on Stacks blockchain to
;; provide trustless event organization with complete community governance.
;; 
;; Core Features:
;; - Decentralized event lifecycle management with creator permissions
;; - Automated registration system with smart capacity enforcement
;; - Integrated payment processing for event admission fees
;; - Real-time participant tracking and event analytics
;; - Community-driven event discovery and transparent participation
;; - Flexible event modification and status management

;; Tracks total number of events created on the platform
(define-data-var next-available-event-identifier uint u0)

;; Comprehensive storage for all event metadata and configuration
(define-map event-registry
    uint ;; event-identifier
    {
        organizer-principal: principal,
        event-name: (string-ascii 100),
        event-description: (string-ascii 500),
        location-details: (string-ascii 200),
        event-timestamp: uint,
        maximum-attendees: uint,
        admission-fee-ustx: uint,
        accepting-registrations: bool
    }
)

;; Tracks individual participant registrations for each event
(define-map participant-registry
    { event-identifier: uint, participant-principal: principal }
    bool
)

;; Maintains real-time count of registered participants per event
(define-map event-attendance-counter
    uint ;; event-identifier
    uint ;; current-participant-count
)

;; System error codes for comprehensive error handling
(define-constant ERR-EVENT-NOT-EXISTS u100)
(define-constant ERR-ACCESS-DENIED u101)
(define-constant ERR-DUPLICATE-EVENT u102)
(define-constant ERR-ATTENDANCE-LIMIT-REACHED u103)
(define-constant ERR-PARTICIPANT-ALREADY-ENROLLED u104)
(define-constant ERR-PAYMENT-TRANSACTION-FAILED u105)
(define-constant ERR-REGISTRATION-CLOSED u106)
(define-constant ERR-EMPTY-EVENT-NAME u107)
(define-constant ERR-EMPTY-EVENT-DESCRIPTION u108)
(define-constant ERR-EMPTY-LOCATION u109)
(define-constant ERR-INVALID-FUTURE-TIMESTAMP u110)
(define-constant ERR-ATTENDANCE-LIMIT-OUT-OF-RANGE u111)
(define-constant ERR-INVALID-ADMISSION-FEE u112)
(define-constant ERR-INVALID-EVENT-IDENTIFIER u113)
(define-constant ERR-PARTICIPANT-NOT-ENROLLED u114)

;; Platform configuration constants for event capacity validation
(define-constant minimum-event-capacity u1)
(define-constant maximum-event-capacity u1000)

;; Validates that text content is not empty
(define-private (has-valid-content (text-input (string-ascii 500)))
    (> (len text-input) u0)
)

;; Checks if event identifier corresponds to an existing event
(define-private (is-valid-event-identifier (event-id uint))
    (< event-id (var-get next-available-event-identifier))
)

;; Verifies timestamp represents a future date
(define-private (is-future-timestamp (target-timestamp uint))
    (> target-timestamp block-height)
)

;; Validates event capacity falls within platform limits
(define-private (is-valid-capacity (capacity uint))
    (and 
        (>= capacity minimum-event-capacity)
        (<= capacity maximum-event-capacity)
    )
)

;; Validates fee amount (currently allows all non-negative values)
(define-private (is-valid-fee (fee-amount uint))
    true
)

;; Safely retrieves event data with error handling
(define-private (get-event-data (event-id uint))
    (match (map-get? event-registry event-id)
        event-info (ok event-info)
        (err ERR-EVENT-NOT-EXISTS)
    )
)

;; Verifies if caller is the event organizer
(define-private (is-event-organizer (event-id uint) (caller-principal principal))
    (match (get-event-data event-id)
        ok-data (is-eq caller-principal (get organizer-principal ok-data))
        err-data false
    )
)

;; Retrieves current participant count for an event
(define-private (get-current-attendance (event-id uint))
    (default-to u0 (map-get? event-attendance-counter event-id))
)

;; Creates a new community event with comprehensive validation
(define-public (create-community-event 
    (event-name (string-ascii 100))
    (event-description (string-ascii 500))
    (location-details (string-ascii 200))
    (event-timestamp uint)
    (maximum-attendees uint)
    (admission-fee-ustx uint)
)
    (let 
        (
            (new-event-id (var-get next-available-event-identifier))
        )
        ;; Validate all input parameters
        (asserts! (has-valid-content event-name) (err ERR-EMPTY-EVENT-NAME))
        (asserts! (has-valid-content event-description) (err ERR-EMPTY-EVENT-DESCRIPTION))
        (asserts! (has-valid-content location-details) (err ERR-EMPTY-LOCATION))
        (asserts! (is-future-timestamp event-timestamp) (err ERR-INVALID-FUTURE-TIMESTAMP))
        (asserts! (is-valid-capacity maximum-attendees) (err ERR-ATTENDANCE-LIMIT-OUT-OF-RANGE))
        (asserts! (is-valid-fee admission-fee-ustx) (err ERR-INVALID-ADMISSION-FEE))
        
        ;; Update event counter for next event
        (var-set next-available-event-identifier (+ new-event-id u1))
        
        ;; Store event information in registry
        (map-set event-registry new-event-id {
            organizer-principal: tx-sender,
            event-name: event-name,
            event-description: event-description,
            location-details: location-details,
            event-timestamp: event-timestamp,
            maximum-attendees: maximum-attendees,
            admission-fee-ustx: admission-fee-ustx,
            accepting-registrations: true
        })
        
        ;; Initialize attendance counter
        (map-set event-attendance-counter new-event-id u0)
        
        (ok new-event-id)
    )
)

;; Updates existing event details (organizer access only)
(define-public (update-event-information 
    (event-id uint)
    (new-event-name (string-ascii 100))
    (new-description (string-ascii 500))
    (new-location (string-ascii 200))
    (new-timestamp uint)
    (new-capacity uint)
    (new-fee uint)
)
    (let
        (
            (current-event-data (unwrap! (get-event-data event-id) (err ERR-EVENT-NOT-EXISTS)))
            (registered-participants (get-current-attendance event-id))
        )
        ;; Validate permissions and input data
        (asserts! (is-valid-event-identifier event-id) (err ERR-INVALID-EVENT-IDENTIFIER))
        (asserts! (is-event-organizer event-id tx-sender) (err ERR-ACCESS-DENIED))
        (asserts! (has-valid-content new-event-name) (err ERR-EMPTY-EVENT-NAME))
        (asserts! (has-valid-content new-description) (err ERR-EMPTY-EVENT-DESCRIPTION))
        (asserts! (has-valid-content new-location) (err ERR-EMPTY-LOCATION))
        (asserts! (is-future-timestamp new-timestamp) (err ERR-INVALID-FUTURE-TIMESTAMP))
        (asserts! (is-valid-capacity new-capacity) (err ERR-ATTENDANCE-LIMIT-OUT-OF-RANGE))
        (asserts! (is-valid-fee new-fee) (err ERR-INVALID-ADMISSION-FEE))
        (asserts! (>= new-capacity registered-participants) (err ERR-ATTENDANCE-LIMIT-REACHED))
        
        ;; Update event registry with new information
        (map-set event-registry event-id {
            organizer-principal: (get organizer-principal current-event-data),
            event-name: new-event-name,
            event-description: new-description,
            location-details: new-location,
            event-timestamp: new-timestamp,
            maximum-attendees: new-capacity,
            admission-fee-ustx: new-fee,
            accepting-registrations: (get accepting-registrations current-event-data)
        })
        
        (ok true)
    )
)

;; Closes event registration to new participants (organizer only)
(define-public (close-event-registration (event-id uint))
    (let
        (
            (current-event-data (unwrap! (get-event-data event-id) (err ERR-EVENT-NOT-EXISTS)))
        )
        (asserts! (is-valid-event-identifier event-id) (err ERR-INVALID-EVENT-IDENTIFIER))
        (asserts! (is-event-organizer event-id tx-sender) (err ERR-ACCESS-DENIED))
        
        ;; Set registration status to closed
        (map-set event-registry event-id 
            (merge current-event-data { accepting-registrations: false })
        )
        
        (ok true)
    )
)

;; Opens event registration for new participants (organizer only)
(define-public (open-event-registration (event-id uint))
    (let
        (
            (current-event-data (unwrap! (get-event-data event-id) (err ERR-EVENT-NOT-EXISTS)))
        )
        (asserts! (is-valid-event-identifier event-id) (err ERR-INVALID-EVENT-IDENTIFIER))
        (asserts! (is-event-organizer event-id tx-sender) (err ERR-ACCESS-DENIED))
        
        ;; Set registration status to open
        (map-set event-registry event-id 
            (merge current-event-data { accepting-registrations: true })
        )
        
        (ok true)
    )
)

;; Registers participant for an event with payment processing
(define-public (register-for-event (event-id uint))
    (let 
        (
            (event-data (unwrap! (get-event-data event-id) (err ERR-EVENT-NOT-EXISTS)))
            (current-participants (get-current-attendance event-id))
            (registration-key { event-identifier: event-id, participant-principal: tx-sender })
        )
        ;; Validate registration eligibility
        (asserts! (is-valid-event-identifier event-id) (err ERR-INVALID-EVENT-IDENTIFIER))
        (asserts! (get accepting-registrations event-data) (err ERR-REGISTRATION-CLOSED))
        (asserts! (< current-participants (get maximum-attendees event-data)) (err ERR-ATTENDANCE-LIMIT-REACHED))
        (asserts! (is-none (map-get? participant-registry registration-key)) (err ERR-PARTICIPANT-ALREADY-ENROLLED))
        
        ;; Process admission fee payment if required
        (if (> (get admission-fee-ustx event-data) u0)
            (unwrap! (stx-transfer? (get admission-fee-ustx event-data) tx-sender (get organizer-principal event-data)) 
                     (err ERR-PAYMENT-TRANSACTION-FAILED))
            true
        )
        
        ;; Complete participant registration
        (map-set participant-registry registration-key true)
        (map-set event-attendance-counter event-id (+ current-participants u1))
        
        (ok true)
    )
)

;; Removes participant registration from an event
(define-public (unregister-from-event (event-id uint))
    (let
        (
            (event-data (unwrap! (get-event-data event-id) (err ERR-EVENT-NOT-EXISTS)))
            (registration-key { event-identifier: event-id, participant-principal: tx-sender })
            (current-participants (get-current-attendance event-id))
        )
        ;; Validate unregistration request
        (asserts! (is-valid-event-identifier event-id) (err ERR-INVALID-EVENT-IDENTIFIER))
        (asserts! (is-some (map-get? participant-registry registration-key)) (err ERR-PARTICIPANT-NOT-ENROLLED))
        (asserts! (> current-participants u0) (err ERR-EVENT-NOT-EXISTS))
        
        ;; Process unregistration
        (map-delete participant-registry registration-key)
        (map-set event-attendance-counter event-id (- current-participants u1))
        
        ;; Note: Automatic refund functionality not implemented
        (ok true)
    )
)

;; Retrieves complete event information for given identifier
(define-read-only (get-event-details (event-id uint))
    (begin
        (asserts! (is-valid-event-identifier event-id) (err ERR-INVALID-EVENT-IDENTIFIER))
        (get-event-data event-id)
    )
)

;; Checks if participant is registered for specific event
(define-read-only (is-participant-registered (event-id uint) (participant-address principal))
    (begin
        (asserts! (is-valid-event-identifier event-id) (err ERR-INVALID-EVENT-IDENTIFIER))
        (ok (default-to false 
            (map-get? participant-registry { event-identifier: event-id, participant-principal: participant-address })
        ))
    )
)

;; Returns current number of registered participants
(define-read-only (get-participant-count (event-id uint))
    (begin
        (asserts! (is-valid-event-identifier event-id) (err ERR-INVALID-EVENT-IDENTIFIER))
        (ok (get-current-attendance event-id))
    )
)

;; Verifies if address has organizer permissions for event
(define-read-only (check-organizer-status (event-id uint) (potential-organizer principal))
    (begin
        (asserts! (is-valid-event-identifier event-id) (err ERR-INVALID-EVENT-IDENTIFIER))
        (ok (is-event-organizer event-id potential-organizer))
    )
)

;; Returns current registration status for event
(define-read-only (get-registration-status (event-id uint))
    (begin
        (asserts! (is-valid-event-identifier event-id) (err ERR-INVALID-EVENT-IDENTIFIER))
        (match (map-get? event-registry event-id)
            event-info (ok (get accepting-registrations event-info))
            (err ERR-EVENT-NOT-EXISTS)
        )
    )
)

;; Validates existence of event identifier
(define-read-only (does-event-exist (event-id uint))
    (begin
        (asserts! (is-valid-event-identifier event-id) (err ERR-INVALID-EVENT-IDENTIFIER))
        (ok (is-some (map-get? event-registry event-id)))
    )
)

;; Calculates available spots remaining for event
(define-read-only (get-available-spots (event-id uint))
    (begin
        (asserts! (is-valid-event-identifier event-id) (err ERR-INVALID-EVENT-IDENTIFIER))
        (match (map-get? event-registry event-id)
            event-info 
            (ok (- (get maximum-attendees event-info) (get-current-attendance event-id)))
            (err ERR-EVENT-NOT-EXISTS)
        )
    )
)

;; Returns total number of events created on platform
(define-read-only (get-total-events-created)
    (ok (var-get next-available-event-identifier))
)

;; Provides comprehensive event statistics and analytics
(define-read-only (get-event-statistics (event-id uint))
    (begin
        (asserts! (is-valid-event-identifier event-id) (err ERR-INVALID-EVENT-IDENTIFIER))
        (match (map-get? event-registry event-id)
            event-info 
            (let
                (
                    (registered-count (get-current-attendance event-id))
                    (total-capacity (get maximum-attendees event-info))
                )
                (ok {
                    registered-participants: registered-count,
                    total-capacity: total-capacity,
                    available-spots: (- total-capacity registered-count),
                    is-full: (is-eq registered-count total-capacity),
                    accepting-registrations: (get accepting-registrations event-info)
                })
            )
            (err ERR-EVENT-NOT-EXISTS)
        )
    )
)