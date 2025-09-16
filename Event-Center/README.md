# Community Event Management Smart Contract

A decentralized platform for transparent community event coordination built on the Stacks blockchain. This smart contract enables autonomous event creation, streamlined participant management, automated payment processing, and real-time capacity monitoring with complete community governance.

## Features

- **Decentralized Event Lifecycle Management**: Create and manage events with organizer permissions
- **Automated Registration System**: Smart capacity enforcement with real-time tracking
- **Integrated Payment Processing**: Handle event admission fees through STX transfers
- **Real-time Participant Tracking**: Monitor attendance and event analytics
- **Community-driven Discovery**: Transparent participation and event visibility
- **Flexible Event Management**: Modify event details and control registration status

## Contract Overview

### Core Data Structures

- **Event Registry**: Stores comprehensive event metadata including organizer, details, capacity, and fees
- **Participant Registry**: Tracks individual registrations for each event
- **Attendance Counter**: Maintains real-time participant counts per event

### Platform Constraints

- Minimum event capacity: 1 participant
- Maximum event capacity: 1000 participants
- Event timestamps must be in the future (based on block height)

## Public Functions

### Event Creation and Management

#### `create-community-event`
Creates a new community event with full validation.

**Parameters:**
- `event-name` (string-ascii 100): Name of the event
- `event-description` (string-ascii 500): Detailed event description
- `location-details` (string-ascii 200): Event location information
- `event-timestamp` (uint): Future block height for event timing
- `maximum-attendees` (uint): Maximum number of participants (1-1000)
- `admission-fee-ustx` (uint): Admission fee in microSTX

**Returns:** Event ID on success

#### `update-event-information`
Updates existing event details (organizer only).

**Parameters:**
- `event-id` (uint): Target event identifier
- `new-event-name` (string-ascii 100): Updated event name
- `new-description` (string-ascii 500): Updated description
- `new-location` (string-ascii 200): Updated location
- `new-timestamp` (uint): Updated event timing
- `new-capacity` (uint): Updated maximum attendees
- `new-fee` (uint): Updated admission fee

**Returns:** Boolean success indicator

### Registration Management

#### `close-event-registration`
Closes event registration to new participants (organizer only).

**Parameters:**
- `event-id` (uint): Target event identifier

#### `open-event-registration`
Opens event registration for new participants (organizer only).

**Parameters:**
- `event-id` (uint): Target event identifier

### Participant Functions

#### `register-for-event`
Registers caller for an event with automatic payment processing.

**Parameters:**
- `event-id` (uint): Target event identifier

**Process:**
1. Validates event exists and accepts registrations
2. Checks capacity availability
3. Prevents duplicate registrations
4. Processes admission fee payment if required
5. Updates participant registry and attendance counter

#### `unregister-from-event`
Removes caller's registration from an event.

**Parameters:**
- `event-id` (uint): Target event identifier

**Note:** Automatic refunds are not currently implemented

## Read-Only Functions

### Event Information

#### `get-event-details`
Retrieves complete event information.

**Parameters:**
- `event-id` (uint): Target event identifier

**Returns:** Event data structure with all metadata

#### `get-event-statistics`
Provides comprehensive event analytics.

**Parameters:**
- `event-id` (uint): Target event identifier

**Returns:** Statistics object containing:
- `registered-participants`: Current participant count
- `total-capacity`: Maximum attendees allowed
- `available-spots`: Remaining capacity
- `is-full`: Boolean indicating if event is at capacity
- `accepting-registrations`: Current registration status

### Participant Queries

#### `is-participant-registered`
Checks if a specific address is registered for an event.

**Parameters:**
- `event-id` (uint): Target event identifier
- `participant-address` (principal): Address to check

#### `get-participant-count`
Returns current number of registered participants.

**Parameters:**
- `event-id` (uint): Target event identifier

### Organizer Functions

#### `check-organizer-status`
Verifies if an address has organizer permissions for an event.

**Parameters:**
- `event-id` (uint): Target event identifier
- `potential-organizer` (principal): Address to verify

### Utility Functions

#### `get-registration-status`
Returns current registration status for an event.

#### `does-event-exist`
Validates existence of an event identifier.

#### `get-available-spots`
Calculates remaining capacity for an event.

#### `get-total-events-created`
Returns total number of events created on the platform.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR-EVENT-NOT-EXISTS | Event identifier does not exist |
| 101 | ERR-ACCESS-DENIED | Caller lacks required permissions |
| 102 | ERR-DUPLICATE-EVENT | Event already exists (unused) |
| 103 | ERR-ATTENDANCE-LIMIT-REACHED | Event has reached maximum capacity |
| 104 | ERR-PARTICIPANT-ALREADY-ENROLLED | Participant already registered |
| 105 | ERR-PAYMENT-TRANSACTION-FAILED | STX transfer failed |
| 106 | ERR-REGISTRATION-CLOSED | Event not accepting new registrations |
| 107 | ERR-EMPTY-EVENT-NAME | Event name cannot be empty |
| 108 | ERR-EMPTY-EVENT-DESCRIPTION | Event description cannot be empty |
| 109 | ERR-EMPTY-LOCATION | Location details cannot be empty |
| 110 | ERR-INVALID-FUTURE-TIMESTAMP | Timestamp must be in the future |
| 111 | ERR-ATTENDANCE-LIMIT-OUT-OF-RANGE | Capacity outside allowed range |
| 112 | ERR-INVALID-ADMISSION-FEE | Invalid fee amount (unused) |
| 113 | ERR-INVALID-EVENT-IDENTIFIER | Invalid event ID |
| 114 | ERR-PARTICIPANT-NOT-ENROLLED | Participant not registered |

## Usage Examples

### Creating an Event

```clarity
(contract-call? .event-management create-community-event
  "Community Hackathon"
  "Join us for a 24-hour coding challenge focused on blockchain innovation"
  "Tech Hub Downtown, 123 Innovation Street"
  u1000000  ;; Future block height
  u50       ;; Maximum 50 attendees
  u1000000  ;; 1 STX admission fee
)
```

### Registering for an Event

```clarity
(contract-call? .event-management register-for-event u0)
```

### Checking Event Details

```clarity
(contract-call? .event-management get-event-details u0)
```

### Getting Event Statistics

```clarity
(contract-call? .event-management get-event-statistics u0)
```

## Security Considerations

- All events require organizer authentication for modifications
- Payment processing uses secure STX transfers
- Capacity limits prevent overselling
- Duplicate registration protection
- Input validation for all parameters
- Access control for administrative functions

## Limitations

- Refund functionality not implemented for unregistrations
- Event timing based on block height rather than calendar time
- No event cancellation mechanism
- Payment flows only to event organizers
- No revenue sharing or platform fees

## Development and Testing

This contract is written in Clarity and designed for the Stacks blockchain. For testing and deployment:

1. Use the Clarinet development environment
2. Test all functions with various edge cases
3. Validate error handling for all error codes
4. Test payment flows with different STX amounts
5. Verify access control mechanisms