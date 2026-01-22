# Spotify Wrapped Embarrassment Hider

A blockchain-based privacy solution for music listeners who want to maintain their street cred while enjoying guilty pleasure tracks.

## Overview

The Spotify Wrapped Embarrassment Hider is a decentralized system built on the Stacks blockchain using Clarity smart contracts. It provides users with tools to selectively filter, suppress, and anonymize their listening data before it becomes public knowledge through services like Spotify Wrapped.

## Problem Statement

Music streaming platforms expose listening habits that users may prefer to keep private. Whether it's an unexpected affinity for Nickelback or an adult's addiction to Disney soundtracks, not all musical preferences need to be broadcast to friends, family, and social media connections.

## Solution

This system implements two core privacy contracts:

1. **Nickelback Play Count Suppressor** - Discretely manages play count data for tracks that users prefer to keep private
2. **Disney Soundtrack Adult Listener Anonymizer** - Protects professional reputation by providing anonymization layers for family-friendly music consumption

## Features

- **Private Listen Tracking**: Secure, blockchain-based recording of listening sessions marked as private
- **Suppression Management**: User-controlled suppression of specific tracks, artists, or genres
- **Anonymization Layer**: Optional anonymization for specific categories of music
- **Decentralized Control**: Full user ownership of their privacy preferences
- **Immutable Audit Trail**: Transparent logging of all privacy actions (visible only to the user)

## Smart Contracts

### nickelback-play-count-suppressor.clar

Manages the suppression of embarrassing play counts with features including:
- Track registration and suppression levels
- Play count encryption and storage
- User-controlled visibility settings
- Emergency reveal functionality (for when you finally own your truth)

### disney-soundtrack-adult-listener-anonymizer.clar

Provides anonymization services for adult listeners of children's music:
- Anonymous listening session creation
- Category-based privacy rules
- Social proof suppression
- Age-appropriate aliasing

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet testing suite

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Node.js and npm
- Git

### Installation

```bash
git clone https://github.com/ubala6484-jpg/Spotify-Wrapped-Embarrassment-Hider.git
cd Spotify-Wrapped-Embarrassment-Hider
npm install
```

### Running Tests

```bash
clarinet test
```

### Contract Validation

```bash
clarinet check
```

## Usage

Deploy the contracts to your preferred Stacks network (testnet/mainnet) and interact with them using the Stacks blockchain explorer or through a custom frontend application.

## Project Structure

```
Spotify-Wrapped-Embarrassment-Hider/
├── contracts/
│   ├── nickelback-play-count-suppressor.clar
│   └── disney-soundtrack-adult-listener-anonymizer.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Security Considerations

- All private listening data is hashed before storage
- User addresses are the only keys to their privacy settings
- No centralized authority can override user preferences
- Smart contracts are immutable once deployed

## Future Enhancements

- Integration with major streaming platforms
- Machine learning-based genre classification
- Social sharing with customizable filters
- Multi-platform support (Apple Music, YouTube Music, etc.)

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for bugs and feature requests.

## License

MIT License - Feel free to use this project for your own embarrassment hiding needs.

## Disclaimer

This is a demonstration project showcasing Clarity smart contract development. Actual integration with music streaming services would require API partnerships and additional infrastructure.

---

**Remember**: What happens in private browsing mode stays in private browsing mode. 🎵
