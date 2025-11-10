# Kharif Sowing Window Rainfall Index

## Overview

The Kharif Sowing Window Rainfall Index is a parametric insurance system built on Stacks blockchain using Clarity smart contracts. It provides coverage for inadequate rainfall during critical sowing windows for agricultural seasons.

## Problem Statement

Farmers face significant risks during the Kharif season (monsoon crop season) when insufficient rainfall during sowing windows can lead to crop failure. Traditional crop insurance often involves lengthy claim processes and subjective assessments. This system provides automated, transparent, and objective coverage based on verifiable rainfall data.

## System Architecture

The system consists of three interconnected smart contracts:

### 1. Sowing Rain Oracle
- **Purpose**: Tracks and stores rainfall measurements during sowing periods
- **Functionality**: 
  - Records 7-15 day rainfall sums for specific geographic regions
  - Monitors rainfall spell distribution patterns
  - Provides historical rainfall data for threshold comparisons
  - Enables authorized data providers to submit verified rainfall measurements

### 2. Crop Calendar Oracle
- **Purpose**: Manages district-level agricultural calendar information
- **Functionality**:
  - Stores optimal sowing windows by district, crop type, and variety
  - Defines critical periods for rainfall monitoring
  - Maintains crop-specific rainfall requirements
  - Enables agricultural authorities to update calendar data

### 3. Shortfall Payouts
- **Purpose**: Automated payout calculation and distribution
- **Functionality**:
  - Compares actual rainfall against percentile thresholds
  - Calculates payout amounts based on shortfall severity
  - Processes claims automatically when conditions are met
  - Manages policy premium collection and fund distribution

## How It Works

1. **Policy Creation**: Farmers purchase parametric insurance policies specifying their district, crop, and coverage amount
2. **Data Collection**: Authorized weather stations submit rainfall data to the Sowing Rain Oracle
3. **Threshold Monitoring**: The system continuously monitors rainfall against district-specific thresholds from the Crop Calendar Oracle
4. **Automatic Trigger**: When rainfall falls below defined percentile thresholds during sowing windows, payouts are automatically triggered
5. **Payout Distribution**: The Shortfall Payouts contract calculates and distributes funds to affected policyholders

## Key Features

- **Transparency**: All policies, data submissions, and payouts are recorded on-chain
- **Objectivity**: Payouts based solely on verifiable rainfall measurements
- **Speed**: Automated payouts eliminate lengthy claim processing
- **Customization**: District and crop-specific parameters ensure relevant coverage
- **Security**: Decentralized oracle system prevents single points of failure

## Use Cases

- **Smallholder Farmers**: Protection against rainfall deficiency during critical sowing periods
- **Agricultural Cooperatives**: Bulk policy management for member farmers
- **Insurance Providers**: Reduced operational costs through automation
- **Government Programs**: Subsidized parametric coverage for vulnerable farming communities

## Technical Requirements

- **Blockchain**: Stacks blockchain
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Data Sources**: Authorized meteorological stations and agricultural departments

## Contract Interactions

```
Farmer → Shortfall Payouts (Purchase Policy)
Weather Station → Sowing Rain Oracle (Submit Data)
Agricultural Dept → Crop Calendar Oracle (Update Sowing Windows)
Sowing Rain Oracle → Shortfall Payouts (Rainfall Query)
Crop Calendar Oracle → Shortfall Payouts (Threshold Query)
Shortfall Payouts → Farmer (Automatic Payout)
```

## Benefits

- **Risk Mitigation**: Protects farmers from rainfall-related sowing failures
- **Financial Inclusion**: Accessible parametric insurance for underserved agricultural communities
- **Data-Driven**: Leverages meteorological data for objective decision-making
- **Cost Efficiency**: Reduced administrative overhead through automation
- **Trust**: Blockchain transparency builds confidence among stakeholders

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for contract deployment
- Access to authorized weather data feeds

### Installation
```bash
git clone <repository-url>
cd Kharif-Sowing-Window-Rainfall-Index
clarinet check
```

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## Future Enhancements

- Multi-peril coverage (drought, excess rainfall, hail)
- Integration with satellite rainfall estimates
- Mobile interface for farmer policy management
- Expanded coverage to Rabi season crops
- Machine learning-based premium calculation

## License

MIT License

## Contact

For questions, partnerships, or technical support, please open an issue in this repository.

---

*Building resilient agricultural systems through blockchain-powered parametric insurance.*
