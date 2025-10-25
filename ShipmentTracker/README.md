# ShipmentTracker Smart Contract

A decentralized package delivery management system built on Stacks blockchain, secured by Bitcoin's consensus mechanism.

## Overview

ShipmentTracker provides a transparent, immutable logistics tracking solution that enables senders, carriers, and recipients to track package deliveries in real-time. Every status update and transfer of custody is permanently recorded on the blockchain, ensuring accountability and trust throughout the delivery process.

## Features

- **Shipment Creation**: Initialize new shipments with tracking numbers and route information
- **Status Updates**: Track packages through multiple delivery stages (Created, In Transit, Out for Delivery, Delivered)
- **Custody Transfers**: Seamlessly hand off packages between carriers with full audit trails
- **Carrier Authorization**: Senders can authorize trusted carriers to update their shipments
- **Complete Event History**: Every shipment maintains a full chronological log of all events
- **Decentralized Trust**: All data is stored immutably on the Stacks blockchain

## Shipment Status Flow

```
STATUS-CREATED (0) → STATUS-IN-TRANSIT (1) → STATUS-OUT-FOR-DELIVERY (2) → STATUS-DELIVERED (3)
```

## Core Functions

### Create Shipment
```clarity
(create-shipment (tracking-number (string-ascii 100)) 
                 (origin-location (string-ascii 100)) 
                 (destination-location (string-ascii 100)))
```
Creates a new shipment entry and returns the unique shipment ID.

### Update Status
```clarity
(update-shipment-status (shipment-id uint) 
                        (new-status uint) 
                        (location (string-ascii 100)) 
                        (notes (string-ascii 256)))
```
Updates a shipment's status. Only the current handler or authorized carriers can perform this action.

### Transfer Custody
```clarity
(transfer-shipment (shipment-id uint) 
                   (new-handler principal) 
                   (location (string-ascii 100)) 
                   (notes (string-ascii 256)))
```
Transfers shipment custody to a new handler and automatically sets status to OUT-FOR-DELIVERY.

### Carrier Management
```clarity
(authorize-carrier (carrier principal))
(revoke-carrier (carrier principal))
```
Senders can authorize or revoke carrier permissions for updating their shipments.

## Read-Only Functions

- `get-shipment`: Retrieve complete shipment information
- `get-event`: Fetch specific event details
- `get-event-count`: Get total number of events for a shipment
- `is-carrier-authorized`: Check if a carrier is authorized by a sender

## Data Structure

### Shipment Record
- `tracking-number`: Unique identifier for the package
- `sender`: Principal who created the shipment
- `current-handler`: Principal currently responsible for the package
- `status`: Current delivery status (0-3)
- `created-at`: Block height when shipment was created
- `last-updated`: Block height of last update
- `origin-location`: Starting point
- `destination-location`: Final destination

### Event Log
- `handler`: Principal who performed the action
- `status`: Status at time of event
- `location`: Geographic location of event
- `timestamp`: Block height when event occurred
- `notes`: Additional context or details

## Use Cases

- **E-commerce Logistics**: Track customer orders from warehouse to doorstep
- **Supply Chain Management**: Monitor shipments across multiple carriers
- **High-Value Goods**: Ensure accountability for valuable or sensitive items
- **Cross-Border Shipping**: Maintain transparent records across jurisdictions
- **Last-Mile Delivery**: Coordinate final delivery handoffs

## Error Codes

- `u100`: Owner-only operation attempted by non-owner
- `u101`: Shipment not found
- `u102`: Unauthorized access attempt
- `u103`: Shipment already exists
- `u104`: Invalid status code provided

## Security Features

- Ownership verification for all state-changing operations
- Authorization system for multi-party logistics
- Immutable audit trail of all shipment events
- Blockchain-secured data integrity

## Development

This contract is written in Clarity, the smart contract language for Stacks. It leverages Bitcoin's security through the Stacks protocol's unique Proof of Transfer consensus mechanism.

## Contributing

Contributions are welcome! Please submit issues and pull requests for any improvements or bug fixes.