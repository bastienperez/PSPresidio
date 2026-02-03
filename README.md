# PSPresidio

PowerShell module for anonymizing sensitive data using [Microsoft Presidio](https://microsoft.github.io/presidio/).

## Description

PSPresidio is a PowerShell wrapper for Presidio Analyzer and Presidio Anonymizer services. It enables automatic detection and anonymization of sensitive information (PII) in text and files, including:

- Person names
- Email addresses
- Phone numbers
- Credit card numbers
- IP addresses
- Locations
- Dates
- And much more...

## Prerequisites

### Presidio Services

Before using this module, you need to have Presidio services running:

#### 1. Installation with Docker (Recommended)

**Presidio Analyzer** (default port 5002):
```bash
docker run -d -p 5002:5002 mcr.microsoft.com/presidio-analyzer:latest
```

**Presidio Anonymizer** (default port 5001):
```bash
docker run -d -p 5001:5001 mcr.microsoft.com/presidio-anonymizer:latest
```

#### 2. Local Installation with Python

You can also install Presidio locally with Python:

```bash
pip install presidio-analyzer presidio-anonymizer
python -m spacy download en_core_web_lg
```

Then start the services:

```bash
# Terminal 1 - Analyzer
presidio-analyzer

# Terminal 2 - Anonymizer  
presidio-anonymizer
```

For more information: [Presidio Getting Started](https://microsoft.github.io/presidio/getting_started/getting_started_text/)

### PowerShell

- PowerShell 5.1 or higher
- PowerShell Core 7.x recommended for best performance

## Installation

```powershell
# Import the module
Import-Module .\PSPresidio.psm1
```

## Available Functions

### Analysis and Detection

- **`Invoke-PSPresidioAnalyze`** - Analyzes text and detects sensitive entities
- **`Get-PSPresidioRecognizers`** - Lists available recognizers
- **`Get-PSPresidioSupportedEntities`** - Lists supported entity types

### Anonymization

- **`Invoke-PSPresidioAnonymize`** - Anonymizes text with analysis results
- **`Get-PSPresidioAnonymizers`** - Lists available anonymizers
- **`Invoke-PSPresidioFullPipeline`** - Analyzes and anonymizes in one operation
- **`Invoke-PSPresidioAnonymizeFile`** - Anonymizes file content

### Other

- **`Test-PSPresidioHealth`** - Checks Analyzer service status
- **`Invoke-PSPresidioDeanonymize`** - De-anonymizes text
- **`Get-PSPresidioDeanonymizers`** - Lists available de-anonymizers

## Usage Examples

### Analyze Text

```powershell
# Simple analysis
$text = "My name is John Doe and my email is john.doe@example.com"
$results = Invoke-PSPresidioAnalyze -Text $text

# With entity filter
$results = Invoke-PSPresidioAnalyze -Text $text -Entities @("PERSON", "EMAIL_ADDRESS")

# With confidence threshold
$results = Invoke-PSPresidioAnalyze -Text $text -ScoreThreshold 0.8
```

### Anonymize Text

```powershell
# Full pipeline
$text = "My name is John Doe, email: john@example.com, phone: 555-1234"
$result = Invoke-PSPresidioFullPipeline -Text $text

Write-Host "Original: $($result.original_text)"
Write-Host "Anonymized: $($result.anonymized_text)"
Write-Host "Entities found: $($result.entities_found.Count)"
```

### Anonymize a File

```powershell
# Simple file
Invoke-PSPresidioAnonymizeFile -FilePath "C:\data\sensitive.txt"

# With options
Invoke-PSPresidioAnonymizeFile `
    -FilePath "C:\data\sensitive.txt" `
    -Language "en" `
    -ScoreThreshold 0.7 `
    -Entities @("PERSON", "EMAIL_ADDRESS", "PHONE_NUMBER")

# Exclude specific entities
Invoke-PSPresidioAnonymizeFile `
    -FilePath "C:\data\sensitive.txt" `
    -ExcludeEntities @("DATE_TIME", "LOCATION")
```

### Handling Large Files

```powershell
# Adjust chunk size (default: 100,000 characters)
Invoke-PSPresidioAnonymizeFile `
    -FilePath "C:\data\largefile.txt" `
    -ChunkSize 50000

# Limit number of chunks processed (for testing)
Invoke-PSPresidioAnonymizeFile `
    -FilePath "C:\data\largefile.txt" `
    -MaxChunks 10
```

### List Supported Entities

```powershell
# For English
Get-PSPresidioSupportedEntities

# For French
Get-PSPresidioSupportedEntities -Language "fr"
```

### Customize Anonymization

```powershell
# Replace with custom values
$anonymizers = @{
    PERSON = @{ type = 'replace'; new_value = '<PERSON>' }
    EMAIL_ADDRESS = @{ type = 'replace'; new_value = '<EMAIL>' }
    DEFAULT = @{ type = 'replace'; new_value = '<REDACTED>' }
}

Invoke-PSPresidioFullPipeline -Text $text -Anonymizers $anonymizers
```

## Common Entity Types

| Entity | Description |
|--------|-------------|
| `PERSON` | Person names |
| `EMAIL_ADDRESS` | Email addresses |
| `PHONE_NUMBER` | Phone numbers |
| `CREDIT_CARD` | Credit card numbers |
| `IBAN_CODE` | IBAN codes |
| `IP_ADDRESS` | IP addresses |
| `LOCATION` | Locations and addresses |
| `DATE_TIME` | Dates and times |
| `URL` | URLs |
| `US_SSN` | US Social Security numbers |
| `MEDICAL_LICENSE` | Medical licenses |
| `US_DRIVER_LICENSE` | US Driver licenses |

The complete list depends on the configured language. Use `Get-PSPresidioSupportedEntities` to see all available entities.

## URI Configuration

By default, the module uses:
- Analyzer: `http://localhost:5002`
- Anonymizer: `http://localhost:5001`

To use custom URIs:

```powershell
Invoke-PSPresidioFullPipeline `
    -Text $text `
    -AnalyzerBaseUri "http://custom-analyzer:5002" `
    -AnonymizerBaseUri "http://custom-anonymizer:5001"
```

## Troubleshooting

### Services Not Responding

Check that Presidio services are running:

```powershell
# Check Analyzer service status
Test-PSPresidioHealth

# Check with Docker
docker ps
```

### "Text exceeds maximum" Error

For large files, adjust the `ChunkSize` parameter:

```powershell
Invoke-PSPresidioAnonymizeFile -FilePath $file -ChunkSize 50000
```

### Slow Performance

For large files:
1. Increase `ChunkSize` if you have enough memory
2. Use `MaxChunks` to partially process the file
3. Limit entities with `-Entities` instead of analyzing everything

## License

This module is a wrapper for Microsoft Presidio. See the [Presidio license](https://github.com/microsoft/presidio/blob/main/LICENSE) for more information.

## Resources

- [Presidio Documentation](https://microsoft.github.io/presidio/)
- [Presidio on GitHub](https://github.com/microsoft/presidio)
- [Presidio Getting Started](https://microsoft.github.io/presidio/getting_started/getting_started_text/)
