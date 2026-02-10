
## Overview

This smart contract provides a transparent and immutable ledger for theatre and event productions. It handles ticket sales, production funding, revenue tracking, and automated profit sharing among cast, crew, and investors.

## Core Features

### Production Management
- Register new theatrical productions with details (title, venue, dates, capacity)
- Set up production budgets and funding goals
- Track production status through different stages (funding, rehearsal, active, completed)

### Ticketing System
- Create and manage different ticket tiers (VIP, premium, standard)
- Handle ticket purchases with blockchain verification
- Track seat assignments and availability
- Prevent double-booking and ticket fraud

### Revenue Distribution
- Define stakeholder roles (producer, director, cast, crew, investors)
- Set revenue share percentages for each stakeholder
- Automate payment distribution after performances
- Track earnings history for all participants

### Financial Tracking
- Record all ticket sales and revenues
- Track production expenses
- Calculate net profits per show
- Generate transparent financial reports

## Data Structures

- **Productions**: Complete production records with metadata
- **Tickets**: Individual ticket records with seat assignments
- **Stakeholders**: Production participants with revenue shares
- **Shows**: Individual performance sessions with dates and attendance
- **Payments**: Historical payment records for transparency

## Security Features

- Producer authorization for production management
- Ticket ownership verification
- Immutable financial records
- Automated calculation preventing manual errors

## Use Cases

1. **Independent Theatre Companies**: Manage small productions with transparent profit sharing
2. **Large Venue Productions**: Handle complex stakeholder arrangements and high ticket volumes
3. **Festival Events**: Coordinate multiple productions with unified ticketing
4. **Touring Shows**: Track revenues across different venues and dates

## Getting Started

```bash
# Check contract syntax
clarinet check

# Run tests
npm test
```

## Contract Functions

### Read-Only Functions
- `get-production`: Retrieve production details
- `get-ticket`: Check ticket information
- `get-stakeholder-share`: View stakeholder revenue allocation
- `get-show-revenue`: Calculate show earnings
- `check-ticket-availability`: Verify seat availability

### Public Functions
- `create-production`: Register new production
- `add-stakeholder`: Register production participant
- `purchase-ticket`: Buy tickets for shows
- `create-show`: Schedule performance date
- `distribute-revenue`: Execute payment distribution
- `record-expense`: Log production costs
- `finalize-production`: Close production and settle accounts

## Technical Specifications

- Written in Clarity for Stacks blockchain
- No external dependencies or trait usage
- Self-contained logic for all operations
- Comprehensive error handling and validation
