@{
    RootModule        = 'IntuneToolkit.psm1'
    ModuleVersion     = '0.3.0'
    GUID              = 'c4f0d7d2-8a6f-4b7a-9c5c-2b0e6b6f7a11'
    Author            = 'Dickson Ojama'
    CompanyName       = 'Community'
    Copyright         = '(c) 2026 Dickson Ojama. All rights reserved.'
    Description       = 'CSV-driven Microsoft Intune user onboarding and offboarding helpers with offline validation and planning.'
    PowerShellVersion = '5.1'
    FunctionsToExport = @(
        'Get-IntuneToolkitGraphScope'
        'Import-IntuneLifecycleRequest'
        'Test-IntuneLifecycleRequest'
        'Get-IntuneLifecyclePlan'
        'Invoke-IntuneOnboarding'
        'Start-IntuneOffboarding'
        'Complete-IntuneOffboarding'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()
    PrivateData       = @{
        PSData = @{
            Tags         = @('MicrosoftIntune', 'MD-102', 'MicrosoftGraph', 'PowerShell', 'Onboarding', 'Offboarding')
            LicenseUri   = 'https://github.com/ojamadickson-creator/intune-toolkit/blob/main/LICENSE'
            ProjectUri   = 'https://github.com/ojamadickson-creator/intune-toolkit'
            ReleaseNotes = 'Design and documentation package with offline planning, CSV validation, and mocked Graph tests.'
        }
    }
}
