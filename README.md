# Mood-Driven Theme Switcher

Aligns editor themes with existential weather

## Overview

The Mood-Driven Theme Switcher is a revolutionary smart contract system that dynamically adjusts your development environment based on your emotional and cognitive state. By analyzing biorhythmic patterns and code complexity signals, this system creates a responsive theming experience that adapts to your workflow.

## Features

### Syntax Highlighter Biorhythm
Maps energy levels to color temperature, creating an adaptive visual experience:
- **High Energy States**: Warmer color temperatures for active coding sessions
- **Low Energy States**: Cooler tones to reduce cognitive load
- **Dynamic Transitions**: Smooth color adjustments based on activity patterns
- **Customizable Thresholds**: Set your own energy-to-color mappings

### Dark Mode Catharsis
Triggers night theme upon cryptic stack traces:
- **Error Detection**: Automatically switches to dark mode when encountering complex errors
- **Stack Trace Analysis**: Identifies frustration-inducing code patterns
- **Mood Recovery**: Provides visual comfort during debugging sessions
- **Persistent State**: Remembers theme preferences across sessions

## Smart Contracts

### 1. syntax-highlighter-biorhythm
Manages the relationship between developer energy levels and visual presentation:
- Tracks energy metrics and timestamps
- Calculates optimal color temperatures
- Stores user preferences and settings
- Provides querying capabilities for theme state

### 2. dark-mode-catharsis
Handles automatic theme switching based on error context:
- Monitors stack trace complexity
- Triggers dark mode transitions
- Maintains error history
- Allows manual overrides

## Technology Stack

- **Language**: Clarity
- **Framework**: Clarinet
- **Blockchain**: Stacks
- **Testing**: Vitest

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone https://github.com/xedos855-del/Mood-Driven-Theme-Switcher.git

# Navigate to project directory
cd Mood-Driven-Theme-Switcher

# Install dependencies
npm install

# Check contract syntax
clarinet check
```

### Running Tests

```bash
# Run all tests
npm test

# Run specific contract tests
clarinet test tests/syntax-highlighter-biorhythm_test.ts
clarinet test tests/dark-mode-catharsis_test.ts
```

## Usage

### Syntax Highlighter Biorhythm

```clarity
;; Set your energy level
(contract-call? .syntax-highlighter-biorhythm set-energy-level u75)

;; Get current color temperature
(contract-call? .syntax-highlighter-biorhythm get-color-temperature tx-sender)

;; Update theme preferences
(contract-call? .syntax-highlighter-biorhythm update-preferences u5000 u8000)
```

### Dark Mode Catharsis

```clarity
;; Report an error event
(contract-call? .dark-mode-catharsis report-error "NullPointerException" u8)

;; Check if dark mode should be active
(contract-call? .dark-mode-catharsis should-activate-dark-mode tx-sender)

;; Manually override theme
(contract-call? .dark-mode-catharsis set-manual-override true)
```

## Contract Architecture

### Data Structures

**Energy State Map**
- Stores user energy levels
- Timestamps for temporal analysis
- Historical data for pattern recognition

**Theme Preferences**
- Color temperature ranges
- Activation thresholds
- User-specific settings

**Error Context**
- Stack trace complexity scores
- Error frequency tracking
- Catharsis trigger states

### Key Functions

**Public Functions**
- Theme configuration and updates
- Energy level reporting
- Error event logging
- State queries

**Read-Only Functions**
- Current theme state retrieval
- Energy level analysis
- Error history queries
- Preference lookups

## Development

### Project Structure

```
Mood-Driven-Theme-Switcher/
├── contracts/
│   ├── syntax-highlighter-biorhythm.clar
│   └── dark-mode-catharsis.clar
├── tests/
│   ├── syntax-highlighter-biorhythm_test.ts
│   └── dark-mode-catharsis_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

### Adding New Features

1. Update the relevant contract in `contracts/`
2. Add corresponding tests in `tests/`
3. Run `clarinet check` to validate syntax
4. Execute tests with `npm test`
5. Update documentation

## Security Considerations

- All state changes require proper authorization
- Energy levels are bounded to prevent overflow
- Error reporting is rate-limited
- Manual overrides include timeout mechanisms

## Roadmap

- [ ] Integration with popular IDEs
- [ ] Machine learning-based energy prediction
- [ ] Community theme templates
- [ ] Multi-language support
- [ ] Real-time collaboration features

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is licensed under the MIT License.

## Contact

- GitHub: [@xedos855-del](https://github.com/xedos855-del)
- Email: xedos855@gmail.com

## Acknowledgments

- Inspired by the intersection of psychology and developer experience
- Built with the Stacks ecosystem
- Special thanks to the Clarity community

---

*Because your code editor should understand your mood, not just your code.*
