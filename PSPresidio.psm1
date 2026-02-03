function Invoke-PSPresidioAnalyze {
    param(
        [Parameter(Mandatory)]
        [string]$Text,
        
        [Parameter(Mandatory = $false)]
        [string]$Language = 'en',
        
        [Parameter(Mandatory = $false)]
        [double]$ScoreThreshold,
        
        [Parameter(Mandatory = $false)]
        [string[]]$Entities,
        
        [Parameter(Mandatory = $false)]
        [string[]]$ExcludeEntities,
        
        [Parameter(Mandatory = $false)]
        [bool]$ReturnDecisionProcess = $false,
        
        [Parameter(Mandatory = $false)]
        [string]$CorrelationId,
        
        [Parameter(Mandatory = $false)]
        [array]$AdHocRecognizers,
        
        [Parameter(Mandatory = $false)]
        [string[]]$Context,
        
        [Parameter(Mandatory = $false)]
        [string]$BaseUri = 'http://localhost:5002'
    )
    
    $uri = "$BaseUri/analyze"
    
    # Handle ExcludeEntities: get all entities and remove excluded ones
    if ($ExcludeEntities -and -not $Entities) {
        try {
            $allEntitiesUri = "$BaseUri/supportedentities?language=$Language"
            $allEntities = Invoke-RestMethod -Uri $allEntitiesUri -Method Get
            $Entities = $allEntities | Where-Object { $_ -notin $ExcludeEntities }
            Write-Verbose "Using entities: $($Entities -join ', ') (excluded: $($ExcludeEntities -join ', '))"
        }
        catch {
            Write-Warning "Could not retrieve supported entities for exclusion: $_"
        }
    }
    
    $body = @{
        text                    = $Text
        language                = $Language
        return_decision_process = $ReturnDecisionProcess
    }
    
    if ($ScoreThreshold) { $body.score_threshold = $ScoreThreshold }
    if ($Entities) { $body.entities = $Entities }
    if ($CorrelationId) { $body.correlation_id = $CorrelationId }
    if ($AdHocRecognizers) { $body.ad_hoc_recognizers = $AdHocRecognizers }
    if ($Context) { $body.context = $Context }
    
    $json = $body | ConvertTo-Json -Depth 10
    
    Invoke-RestMethod -Uri $uri -Method Post -Body $json -ContentType 'application/json'
}

function Get-PSPresidioRecognizers {
    param(
        [Parameter(Mandatory = $false)]
        [string]$Language = 'en',
        
        [Parameter(Mandatory = $false)]
        [string]$BaseUri = 'http://localhost:5002'
    )
    
    $uri = "$BaseUri/recognizers?language=$Language"
    
    Invoke-RestMethod -Uri $uri -Method Get
}

function Get-PSPresidioSupportedEntities {
    param(
        [Parameter(Mandatory = $false)]
        [string]$Language = 'en',
        
        [Parameter(Mandatory = $false)]
        [string]$BaseUri = 'http://localhost:5002'
    )
    
    $uri = "$BaseUri/supportedentities?language=$Language"
    
    Invoke-RestMethod -Uri $uri -Method Get
}

function Invoke-PSPresidioAnonymize {
    param(
        [Parameter(Mandatory)]
        [string]$Text,
        
        [Parameter(Mandatory)]
        [array]$AnalyzerResults,
        
        [Parameter(Mandatory = $false)]
        [hashtable]$Anonymizers = @{ DEFAULT = @{ type = 'replace'; new_value = 'ANONYMIZED' } },
        
        [Parameter(Mandatory = $false)]
        [string]$BaseUri = 'http://localhost:5001'
    )
    
    $uri = "$BaseUri/anonymize"
    
    $body = @{
        text             = $Text
        analyzer_results = $AnalyzerResults
        anonymizers      = $Anonymizers
    } | ConvertTo-Json -Depth 10
    
    Invoke-RestMethod -Uri $uri -Method Post -Body $body -ContentType 'application/json'
}

function Get-PSPresidioAnonymizers {
    param(
        [Parameter(Mandatory = $false)]
        [string]$BaseUri = 'http://localhost:5001'
    )
    
    $uri = "$BaseUri/anonymizers"
    
    Invoke-RestMethod -Uri $uri -Method Get
}

function Invoke-PSPresidioDeanonymize {
    param(
        [Parameter(Mandatory)]
        [string]$Text,
        
        [Parameter(Mandatory)]
        [array]$AnonymizerResults,
        
        [Parameter(Mandatory)]
        [hashtable]$Deanonymizers,
        
        [Parameter(Mandatory = $false)]
        [string]$BaseUri = 'http://localhost:5001'
    )
    
    $uri = "$BaseUri/deanonymize"
    
    $body = @{
        text               = $Text
        anonymizer_results = $AnonymizerResults
        deanonymizers      = $Deanonymizers
    } | ConvertTo-Json -Depth 10
    
    Invoke-RestMethod -Uri $uri -Method Post -Body $body -ContentType 'application/json'
}

function Get-PSPresidioDeanonymizers {
    param(
        [Parameter(Mandatory = $false)]
        [string]$BaseUri = 'http://localhost:5001'
    )
    
    $uri = "$BaseUri/deanonymizers"
    
    Invoke-RestMethod -Uri $uri -Method Get
}

function Test-PSPresidioHealth {
    param(
        [Parameter(Mandatory = $false)]
        [string]$BaseUri = 'http://localhost:5002'
    )
    
    $uri = "$BaseUri/health"
    
    Invoke-RestMethod -Uri $uri -Method Get
}

function Invoke-PSPresidioFullPipeline {
    param(
        [Parameter(Mandatory)]
        [string]$Text,
        
        [Parameter(Mandatory = $false)]
        [string]$Language = 'en',
        
        [Parameter(Mandatory = $false)]
        [double]$ScoreThreshold,
        
        [Parameter(Mandatory = $false)]
        [string[]]$Entities,
        
        [Parameter(Mandatory = $false)]
        [string[]]$ExcludeEntities,
        
        [Parameter(Mandatory = $false)]
        [hashtable]$Anonymizers = @{ DEFAULT = @{ type = 'replace'; new_value = 'ANONYMIZED' } },
        
        [Parameter(Mandatory = $false)]
        [string]$AnalyzerBaseUri = 'http://localhost:5002',
        
        [Parameter(Mandatory = $false)]
        [string]$AnonymizerBaseUri = 'http://localhost:5001'
    )
    
    $analyzeParams = @{
        Text     = $Text
        Language = $Language
        BaseUri  = $AnalyzerBaseUri
    }
    
    if ($ScoreThreshold) { $analyzeParams.ScoreThreshold = $ScoreThreshold }
    if ($Entities) { $analyzeParams.Entities = $Entities }
    if ($ExcludeEntities) { $analyzeParams.ExcludeEntities = $ExcludeEntities }
    
    $analyzerResults = Invoke-PSPresidioAnalyze @analyzeParams
    
    if ($analyzerResults.Count -eq 0) {
        return @{
            original_text   = $Text
            anonymized_text = $Text
            entities_found  = @()
        }
    }
    
    $anonymizeResult = Invoke-PSPresidioAnonymize -Text $Text -AnalyzerResults $analyzerResults -Anonymizers $Anonymizers -BaseUri $AnonymizerBaseUri
    
    return @{
        original_text         = $Text
        anonymized_text       = $anonymizeResult.text
        entities_found        = $analyzerResults
        anonymization_details = $anonymizeResult.items
    }
}

function Invoke-PSPresidioAnonymizeFile {
    <#
    .SYNOPSIS
        Anonymizes the content of a file and creates a new anonymized file.
    
    .DESCRIPTION
        Reads the content of a file, anonymizes it using Presidio, and creates
        a new file with the same name but with ".anonymized" appended, in the same directory.
    
    .PARAMETER FilePath
        Path to the file to anonymize.
    
    .PARAMETER Language
        Language of the text. Default is 'en'.
    
    .PARAMETER ScoreThreshold
        Minimum confidence score for entity detection.
    
    .PARAMETER Entities
        Specific entities to detect.
    
    .PARAMETER ExcludeEntities
        Specific entities to exclude from detection. Cannot be used with -Entities parameter.
    
    .PARAMETER Anonymizers
        Custom anonymizers configuration.
    
    .PARAMETER ChunkSize
        Maximum number of characters per chunk for large files. Default is 100000.
    
    .PARAMETER MaxChunks
        Maximum number of chunks to process. If 0 (default), processes all chunks. Useful for testing or limiting processing time.
    
    .PARAMETER Encoding
        File encoding. Default is 'UTF8'.
    
    .PARAMETER AnalyzerBaseUri
        Base URI for the Presidio Analyzer service.
    
    .PARAMETER AnonymizerBaseUri
        Base URI for the Presidio Anonymizer service.
    
    .EXAMPLE
        Invoke-PSPresidioAnonymizeFile -FilePath "C:\data\sensitive.txt"
    
    .EXAMPLE
        Invoke-PSPresidioAnonymizeFile -FilePath "C:\data\info.txt" -Language "fr" -Entities @("PERSON", "EMAIL")
    
    .EXAMPLE
        Invoke-PSPresidioAnonymizeFile -FilePath "C:\data\info.txt" -ExcludeEntities @("DATE_TIME", "LOCATION")
    #>
    param(
        [Parameter(Mandatory)]
        [ValidateScript({ Test-Path $_ -PathType Leaf })]
        [string]$FilePath,
        
        [Parameter(Mandatory = $false)]
        [string]$Language = 'en',
        
        [Parameter(Mandatory = $false)]
        [double]$ScoreThreshold,
        
        [Parameter(Mandatory = $false)]
        [string[]]$Entities,
        
        [Parameter(Mandatory = $false)]
        [string[]]$ExcludeEntities,
        
        [Parameter(Mandatory = $false)]
        [hashtable]$Anonymizers = @{ DEFAULT = @{ type = 'replace'; new_value = 'ANONYMIZED' } },
        
        [Parameter(Mandatory = $false)]
        [int]$ChunkSize = 100000,
        
        [Parameter(Mandatory = $false)]
        [int]$MaxChunks = 0,
        
        [Parameter(Mandatory = $false)]
        [string]$Encoding = 'UTF8',
        
        [Parameter(Mandatory = $false)]
        [string]$AnalyzerBaseUri = 'http://localhost:5002',
        
        [Parameter(Mandatory = $false)]
        [string]$AnonymizerBaseUri = 'http://localhost:5001'
    )
    
    try {
        # Read file content
        $fileContent = Get-Content -Path $FilePath -Raw -Encoding $Encoding
        
        if ([string]::IsNullOrWhiteSpace($fileContent)) {
            Write-Warning "File is empty or contains only whitespace: $FilePath"
            return
        }
        
        $fileLength = $fileContent.Length
        
        if ($fileLength -le $ChunkSize) {
            # Process small file normally
            Write-Host "Processing file (size: $fileLength characters)..." -ForegroundColor Cyan
            
            $pipelineParams = @{
                Text               = $fileContent
                Language           = $Language
                Anonymizers        = $Anonymizers
                AnalyzerBaseUri    = $AnalyzerBaseUri
                AnonymizerBaseUri  = $AnonymizerBaseUri
            }
            
            if ($ScoreThreshold) { $pipelineParams.ScoreThreshold = $ScoreThreshold }
            if ($Entities) { $pipelineParams.Entities = $Entities }
            if ($ExcludeEntities) { $pipelineParams.ExcludeEntities = $ExcludeEntities }
            
            $result = Invoke-PSPresidioFullPipeline @pipelineParams
            $anonymizedText = $result.anonymized_text
            $allEntities = $result.entities_found
            $allDetails = $result.anonymization_details
        }
        else {
            # Process large file in chunks
            $numChunks = [Math]::Ceiling($fileLength / $ChunkSize)
            $chunksToProcess = if ($MaxChunks -gt 0 -and $MaxChunks -lt $numChunks) { $MaxChunks } else { $numChunks }
            
            if ($MaxChunks -gt 0 -and $MaxChunks -lt $numChunks) {
                Write-Host "File is large ($fileLength characters). Processing $chunksToProcess of $numChunks chunks (limited by MaxChunks parameter)..." -ForegroundColor Yellow
            } else {
                Write-Host "File is large ($fileLength characters). Processing in $numChunks chunks of $ChunkSize characters..." -ForegroundColor Yellow
            }
            
            $anonymizedText = ""
            $allEntities = @()
            $allDetails = @()
            $chunkNumber = 0
            
            for ($i = 0; $i -lt $fileLength; $i += $ChunkSize) {
                $chunkNumber++
                
                # Stop if MaxChunks limit is reached
                if ($MaxChunks -gt 0 -and $chunkNumber -gt $MaxChunks) {
                    Write-Host "Stopping at chunk $MaxChunks as requested (MaxChunks limit reached)" -ForegroundColor Yellow
                    # Add remaining unprocessed content
                    $remainingContent = $fileContent.Substring($i)
                    $anonymizedText += $remainingContent
                    break
                }
                $remainingLength = $fileLength - $i
                $currentChunkSize = [Math]::Min($ChunkSize, $remainingLength)
                $chunk = $fileContent.Substring($i, $currentChunkSize)
                
                Write-Host "Processing chunk $chunkNumber/$chunksToProcess..." -ForegroundColor Cyan
                
                $pipelineParams = @{
                    Text               = $chunk
                    Language           = $Language
                    Anonymizers        = $Anonymizers
                    AnalyzerBaseUri    = $AnalyzerBaseUri
                    AnonymizerBaseUri  = $AnonymizerBaseUri
                }
                
                if ($ScoreThreshold) { $pipelineParams.ScoreThreshold = $ScoreThreshold }
                if ($Entities) { $pipelineParams.Entities = $Entities }
                if ($ExcludeEntities) { $pipelineParams.ExcludeEntities = $ExcludeEntities }
                
                $chunkResult = Invoke-PSPresidioFullPipeline @pipelineParams
                
                $anonymizedText += $chunkResult.anonymized_text
                
                # Adjust entity positions for the complete file
                foreach ($entity in $chunkResult.entities_found) {
                    $entity.start += $i
                    $entity.end += $i
                    $allEntities += $entity
                }
                
                if ($chunkResult.anonymization_details) {
                    foreach ($detail in $chunkResult.anonymization_details) {
                        $detail.start += $i
                        $detail.end += $i
                        $allDetails += $detail
                    }
                }
            }
            
            Write-Host "All chunks processed successfully!" -ForegroundColor Green
        }
        
        # Create output file path
        $fileInfo = Get-Item -Path $FilePath
        $outputPath = Join-Path -Path $fileInfo.DirectoryName -ChildPath "$($fileInfo.Name).anonymized"
        
        # Write anonymized content to new file
        Set-Content -Path $outputPath -Value $anonymizedText -Encoding $Encoding -NoNewline
        
        Write-Host "Anonymized file created: $outputPath" -ForegroundColor Green
        Write-Host "Total entities found: $($allEntities.Count)" -ForegroundColor Cyan
        
        return @{
            original_file         = $FilePath
            anonymized_file       = $outputPath
            entities_found        = $allEntities
            anonymization_details = $allDetails
        }
    }
    catch {
        Write-Error "Failed to anonymize file: $_"
        throw
    }
}

Export-ModuleMember -Function @(
    'Invoke-PSPresidioAnalyze',
    'Get-PSPresidioRecognizers',
    'Get-PSPresidioSupportedEntities',
    'Invoke-PSPresidioAnonymize',
    'Get-PSPresidioAnonymizers',
    'Invoke-PSPresidioDeanonymize',
    'Get-PSPresidioDeanonymizers',
    'Test-PSPresidioHealth',
    'Invoke-PSPresidioFullPipeline',
    'Invoke-PSPresidioAnonymizeFile'
)