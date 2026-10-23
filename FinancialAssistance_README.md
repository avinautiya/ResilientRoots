# Financial Assistance Feature

## Overview

The Financial Assistance tab provides comprehensive financial recovery tools for flood-affected individuals. It integrates with the NOAA flood map and provides four main panels:

1. **Damage Cost Estimator & Recovery Planner**
2. **Aid & Relief Finder**
3. **Income & Job Recovery**
4. **Risk Prevention & Preparedness**

## Features

### 1. Damage Cost Estimator & Recovery Planner

- **Property Information**: Select property type and enter square footage
- **Damage Categories**: Choose from 10 different damage categories (walls, flooring, electrical, etc.)
- **Photo Upload**: Upload damage photos with AI-powered classification
- **Cost Estimation**: Heuristic engine provides cost ranges based on property type and severity
- **GPT Integration**: Generates recovery summaries, next steps, and mitigation tips
- **Task Integration**: Automatically adds recovery tasks to the main checklist
- **Export Bundle**: Generate PDF reports with estimates and photos

### 2. Aid & Relief Finder

- **Pre-loaded Programs**: FEMA, Community Relief, Emergency Micro-loans, Red Cross
- **Location-based Filtering**: Shows programs available in user's ZIP code
- **Application Assistance**: GPT-powered application narrative generation
- **Community Matching Board**: Post requests for help or offer assistance
- **Anonymous Posting**: Option to post requests anonymously

### 3. Income & Job Recovery

- **Job Categories**: Cleanup, repair, transport, childcare, cooking, other
- **Community Job Board**: Post and find flood-relevant gigs
- **GPT Assistance**: Generate job listings and help requests
- **Reputation System**: Simple thumbs-up rating system
- **Location-based Matching**: Jobs filtered by ZIP code

### 4. Risk Prevention & Preparedness

- **Savings Simulator**: Calculate timeline to save for flood recovery costs
- **Emergency Kit Builder**: Pre-loaded kit with 10 essential items
- **Risk Assessment**: Flood frequency analysis and insurance implications
- **Resilience Score**: 0-100 score based on preparedness level
- **GPT Advice**: Personalized savings and risk mitigation advice

## Integration Points

### Flood Map Integration
- "Review Financial Impact" button in flood alert details
- Automatic severity detection and risk assessment
- Location-based program filtering

### Task List Integration
- All actionable items can be added to the main recovery checklist
- Automatic task generation from damage estimates
- Priority-based task management

### Chatbot Integration
- Financial assistance context button in toolbar
- Pre-loaded with user's financial data
- Tailored responses based on current estimates and aid status

## Data Models

### Core Models
- `DamageEstimate`: Property damage assessment with cost ranges
- `AidProgram`: Available assistance programs with eligibility criteria
- `AidRequest`: Community matching requests/offers
- `JobPost`: Community job board posts
- `SavingsPlan`: Personal savings planning
- `EmergencyKit`: Emergency preparedness kit
- `RiskProfile`: Risk assessment and resilience scoring

### Cost Estimation Engine
- Base costs for 10 damage categories
- Property type multipliers (single-family, apartment, etc.)
- Severity multipliers (minor, moderate, severe, catastrophic)
- Square footage adjustments

## GPT Integration

### Prompt Templates
- **Damage Summary**: Cost analysis, next steps, mitigation tips
- **Aid Application**: Program-specific application narratives
- **Job Listing**: Service offering and help request generation
- **Risk Explanation**: Insurance implications and mitigation actions
- **Savings Advice**: Timeline calculation and habit suggestions

### Context Awareness
- User location and flood severity
- Current damage estimates
- Aid application status
- Preparedness level

## Usage Flow

1. **Flood Detection**: User receives flood alert on map
2. **Financial Review**: Click "Review Financial Impact" from alert
3. **Damage Assessment**: Use estimator to assess property damage
4. **Aid Application**: Find and apply for relevant assistance programs
5. **Job Recovery**: Post or find community work opportunities
6. **Preparedness**: Build emergency kit and savings plan
7. **Ongoing Support**: Use chatbot for personalized advice

## Technical Implementation

### Services
- `FinancialAssistanceService`: Main data management
- `LocationService`: User location and flood severity tracking
- `ExportService`: PDF generation for recovery bundles
- `OpenAIService`: GPT integration for all text generation

### Data Persistence
- UserDefaults for local storage
- JSON encoding/decoding for complex objects
- Automatic data loading and saving

### UI Components
- TabView with custom tab bar
- ScrollView panels for each section
- Sheet presentations for detailed views
- Form-based input collection

## Future Enhancements

1. **Real-time Aid Updates**: Live feed of new assistance programs
2. **Insurance Integration**: Direct connection to insurance providers
3. **Contractor Matching**: Verified contractor recommendations
4. **Community Chat**: Real-time community support chat
5. **Progress Tracking**: Visual progress indicators for recovery
6. **Multi-language Support**: Internationalization for diverse communities
7. **Offline Mode**: Cached data for offline use
8. **Advanced Analytics**: Recovery trend analysis and predictions

## Privacy & Security

- Anonymous posting options for sensitive requests
- Local data storage with optional cloud sync
- No external API dependencies beyond OpenAI
- User-controlled data sharing

## Accessibility

- VoiceOver support for all UI elements
- High contrast mode compatibility
- Dynamic text sizing
- Keyboard navigation support 