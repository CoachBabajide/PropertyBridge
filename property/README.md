# Property Bridge

Secure escrow for real estate transactions with milestone-based fund release.

## What It Does

Property Bridge manages the entire real estate transaction lifecycle from earnest money deposit through closing. Funds are held in escrow and released only when all milestones (inspection, appraisal, title) are completed.

## Key Features

- **Milestone-Based Release**: Funds released only after verification
- **Multi-Party System**: Buyer, seller, and optional agent
- **Contingency Tracking**: Inspection, appraisal, title clearance
- **Dispute Resolution**: Admin-mediated conflict resolution
- **Agent Commissions**: Automatic 3% commission for agents
- **Platform Fee**: 2.5% on completed transactions
- **Complete Audit Trail**: All actions recorded on-chain

## How It Works

1. **Create Escrow**: Buyer creates escrow with property details
2. **Earnest Deposit**: Buyer deposits earnest money (e.g., 1-3%)
3. **Inspection**: Property inspection completed and recorded
4. **Appraisal**: Property appraisal verified
5. **Title Check**: Title cleared by seller/title company
6. **Closing Funds**: Buyer deposits remaining amount
7. **Complete**: All parties sign off, funds released

## Core Functions

**Escrow Creation:**
- `create-escrow` - Initiate new property transaction

**Milestone Completion:**
- `deposit-earnest-money` - Buyer deposits initial funds
- `complete-inspection` - Record inspection results
- `complete-appraisal` - Record appraisal results
- `clear-title` - Confirm title is clear
- `deposit-closing-funds` - Buyer deposits remaining balance

**Transaction Finalization:**
- `complete-closing` - Release funds to all parties
- `cancel-escrow` - Cancel before earnest deposit

**Dispute Management:**
- `initiate-dispute` - Buyer or seller raises concern
- `resolve-dispute` - Admin resolves with refund decision

**Agent Functions:**
- `withdraw-agent-commission` - Claim earned commission

## Transaction Flow
```
1. PENDING
   ↓ (create-escrow)
   
2. EARNEST-DEPOSITED
   ↓ (deposit-earnest-money)
   
3. INSPECTION-PASSED
   ↓ (complete-inspection)
   
4. APPRAISAL-PASSED
   ↓ (complete-appraisal)
   
5. READY-TO-CLOSE
   ↓ (clear-title)
   
6. FUNDS-DEPOSITED
   ↓ (deposit-closing-funds)
   
7. COMPLETED
   ↓ (complete-closing)
```

## Milestones

**Earnest Money:**
- Typically 1-3% of purchase price
- Shows buyer's serious intent
- Refundable if contingencies fail

**Inspection Contingency:**
- Property inspection completed
- Pass/fail recorded
- Buyer can back out if fails

**Appraisal Contingency:**
- Property valued at purchase price
- Protects lender and buyer
- Can renegotiate if low

**Title Clearance:**
- No liens or ownership issues
- Title insurance obtained
- Seller responsibility

**Closing:**
- Remaining balance deposited
- All contingencies met
- Funds released to parties

## Payment Distribution

**Example Transaction: $300,000**
```
Purchase Price: $300,000

Earnest Deposit: $9,000 (3%)
Closing Funds: $291,000

Distribution:
- Seller: $282,450 (94.15%)
- Agent: $9,000 (3%)
- Platform: $7,500 (2.5%)
- Escrow Pool: $1,050 (buffer)

Total Buyer Paid: $300,000
```

## Dispute Resolution

**Who Can Dispute:**
- Buyer
- Seller

**Common Reasons:**
- Failed inspection
- Appraisal issues
- Title problems
- Seller default
- Buyer financing fell through

**Resolution Process:**
1. Party initiates dispute
2. Escrow status → "disputed"
3. Admin reviews evidence
4. Admin decides refund or award
5. Funds released accordingly

## Agent Commission

**Automatic Calculation:**
- 3% of purchase price
- Held in escrow during transaction
- Released upon closing
- Agent can withdraw anytime after

**Example:**
```
Property: $500,000
Agent Commission: $15,000 (3%)
Agent calls withdraw-agent-commission
Receives: $15,000
```

## Property Details Tracked

**On-Chain Data:**
- Property ID (MLS #, tax ID, etc.)
- Full address
- Property type (house, condo, land, etc.)
- Square footage
- Optional description

**Example:**
```
Property ID: "MLS-12345"
Address: "123 Main St, Austin, TX 78701"
Type: "Single Family"
Square Feet: 2,500
Description: "3 bed, 2 bath, renovated kitchen"
```

## Use Cases

**Residential Sales:**
- Single-family homes
- Condominiums
- Townhouses
- Multi-family properties

**Commercial Sales:**
- Office buildings
- Retail spaces
- Industrial properties
- Mixed-use developments

**Land Transactions:**
- Raw land
- Development lots
- Agricultural property
- Investment parcels

## Security Features

- Milestone-based release prevents premature payments
- Multi-party approval for closing
- Dispute resolution mechanism
- Agent stake in successful transaction
- Platform oversight
- Immutable transaction record

## Benefits

**For Buyers:**
- Funds protected until milestones met
- Contingency protection
- Transparent process
- Dispute recourse

**For Sellers:**
- Guaranteed earnest money
- Automated closing
- Reduced fraud risk
- Fast settlement

**For Agents:**
- Automatic commission tracking
- Guaranteed payment on close
- Professional credibility
- Simplified accounting

**For Platform:**
- Fee on successful transactions
- Reduced fraud
- Compliance support
- Market insights

## Example Transaction

**Property:** 123 Oak Lane, Denver, CO  
**Purchase Price:** $450,000  
**Earnest Deposit:** $13,500 (3%)  

**Timeline:**
```
Day 1: Escrow created
Day 3: Earnest money deposited ($13,500)
Day 10: Inspection completed (passed)
Day 15: Appraisal completed ($455,000 value)
Day 20: Title cleared
Day 25: Buyer deposits closing funds ($436,500)
Day 30: Closing completed

Distribution:
- Seller: $423,000
- Agent: $13,500
- Platform: $11,250
- Buyer Closing Costs: $2,250

Data Tracked
Per Escrow:

Property and transaction details
All parties (buyer, seller, agent)
Purchase price and deposits
Milestone completion status
Transaction status
Timestamps

Per User:

Buyer escrows (up to 50)
Seller escrows (up to 50)
Agent commissions earned

Platform Stats:

Total transaction volume
Number of escrows
Commission tracking