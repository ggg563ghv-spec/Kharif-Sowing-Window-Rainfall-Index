## Overview

This PR introduces three core smart contracts for the Kharif Sowing Window Rainfall Index parametric insurance system. The implementation provides automated, blockchain-based insurance coverage for farmers facing rainfall deficits during critical sowing periods.

## Contracts Implemented

### 1. Sowing Rain Oracle (`sowing-rain-oracle.clar`)

**Purpose**: Manages rainfall data collection and storage for 7-15 day sowing windows.

**Key Features**:
- Authorized data provider management
- Rainfall record storage with district, period, and year granularity
- Spell distribution tracking (1-3 days, 4-7 days, 8+ days)
- Historical rainfall data for percentile analysis
- Data verification and quality tracking

**Public Functions**:
- `add-data-provider`: Authorize weather stations to submit data
- `submit-rainfall-data`: Record rainfall measurements for specific periods
- `submit-spell-distribution`: Track rainfall spell patterns
- `submit-historical-data`: Store annual rainfall records

**Read-Only Functions**:
- `get-rainfall-data`: Query rainfall for specific district/period
- `get-spell-distribution`: Retrieve spell patterns
- `get-historical-data`: Access historical rainfall records

### 2. Crop Calendar Oracle (`crop-calendar-oracle.clar`)

**Purpose**: Maintains district-level sowing windows, crop characteristics, and rainfall thresholds.

**Key Features**:
- Sowing window definition by district, crop, and variety
- Rainfall threshold management (10th, 25th, 50th percentiles)
- Crop characteristic registration (duration, water requirements, drought tolerance)
- District climate zone classification
- Authorized agricultural official management

**Public Functions**:
- `set-sowing-window`: Define optimal planting periods for crops
- `set-rainfall-thresholds`: Configure percentile-based triggers
- `register-crop`: Record crop characteristics and requirements
- `set-district-climate`: Store climate zone information

**Read-Only Functions**:
- `get-sowing-window`: Retrieve sowing period for crop/district
- `get-thresholds`: Query rainfall trigger points
- `get-crop-info`: Access crop characteristics
- `get-district-climate`: Fetch climate zone data

### 3. Shortfall Payouts (`shortfall-payouts.clar`)

**Purpose**: Automated payout calculation and distribution when rainfall falls below thresholds.

**Key Features**:
- Policy purchase and premium calculation
- Configurable premium rates per district-crop combination
- Automatic claim processing based on rainfall shortfall
- Proportional payout scaling (0-100% of coverage)
- Policy tracking per farmer
- Fund balance management

**Public Functions**:
- `purchase-policy`: Buy parametric insurance coverage
- `process-claim`: Trigger payout based on rainfall data
- `set-premium-rate`: Configure insurance pricing (owner only)
- `add-funds`: Add reserves to the contract

**Read-Only Functions**:
- `get-policy`: Retrieve policy details
- `get-claim`: Check claim status and payout
- `get-farmer-policy-count`: Count farmer's active policies
- `get-contract-stats`: View total premiums, payouts, and balance

## Technical Implementation

**Contract Standards**:
- Pure Clarity implementation (no traits or cross-contract calls)
- Comprehensive error handling with descriptive error codes
- Authorization controls for data submission
- Input validation for all parameters

**Data Structures**:
- Maps for efficient data lookup by composite keys
- String-ascii types for district, crop, and variety names
- Uint types for all numerical values (rainfall, amounts, dates)
- Principal-based authorization and tracking

**Security Features**:
- Owner-only administrative functions
- Authorized provider verification for data submission
- Policy activation status tracking
- Claim double-processing prevention
- Fund balance checks before payouts

## System Workflow

1. **Setup Phase**:
   - Contract owner authorizes weather stations and agricultural officials
   - Officials configure sowing windows and rainfall thresholds
   - Premium rates are set for district-crop combinations

2. **Policy Purchase**:
   - Farmers purchase policies specifying district, crop, variety, and coverage amount
   - Premium automatically calculated based on configured rates
   - Policy stored with activation period and coverage details

3. **Data Collection**:
   - Authorized weather stations submit rainfall data during sowing windows
   - Spell distribution and historical data recorded for analysis

4. **Claim Processing**:
   - Contract owner processes claims by comparing actual vs. threshold rainfall
   - Shortfall percentage calculated automatically
   - Payout amount determined (proportional to shortfall up to 100% coverage)
   - Funds distributed and policy marked as processed

## Contract Statistics

- **Sowing Rain Oracle**: 248 lines, 7 public functions, 6 read-only functions
- **Crop Calendar Oracle**: 305 lines, 7 public functions, 7 read-only functions
- **Shortfall Payouts**: 327 lines, 6 public functions, 6 read-only functions

**Total**: 880 lines of production Clarity code

## Testing

All contracts pass `clarinet check` validation with:
- ✔ 3 contracts checked
- Proper type checking across all functions
- Valid Clarity syntax throughout

## Use Case Example

**Scenario**: Rice farmer in Maharashtra district purchases insurance for Kharif 2025 season

1. Farmer calls `purchase-policy` with:
   - District: "Maharashtra-Nashik"
   - Crop: "Rice", Variety: "Basmati-370"
   - Coverage: 50,000 STX
   - Period: Days 150-165 (June sowing window)

2. Weather station submits daily rainfall via `submit-rainfall-data`

3. After sowing window closes, recorded rainfall: 45mm vs. threshold: 75mm (40% shortfall)

4. Contract owner calls `process-claim`:
   - Shortfall: 40% → Payout: 40,000 STX (80% of coverage)
   - Funds automatically allocated to farmer
   - Policy marked as processed

## Future Enhancements

- Integration with oracle networks for automated data feeds
- Multi-signature authorization for critical operations
- Graduated payout tiers based on shortfall severity
- Subsidy pool management for government programs
- Cross-season policy bundling

## Dependencies

- Clarinet >= 2.0
- Stacks blockchain
- No external contract dependencies (standalone implementation)

---

**Smart Contracts Ready for Review and Deployment**
