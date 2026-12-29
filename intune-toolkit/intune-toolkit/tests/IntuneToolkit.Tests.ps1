BeforeAll {
    $script:modulePath = Join-Path $PSScriptRoot '..\src\IntuneToolkit.psd1'
    $script:repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
    Import-Module $script:modulePath -Force

    $script:header = 'Action,UserPrincipalName,DisplayName,GivenName,Surname,MailNickname,JobTitle,Department,OfficeLocation,UsageLocation,LicenseSkuPartNumber,GroupIds,DeviceSerial,DeviceAction,RemoveLicenseSkuPartNumbers,RemoveGroupIds'
    $script:groupA = '11111111-1111-1111-1111-111111111111'
    $script:onboardRow = "Onboard,test.user@contoso.example,Test User,Test,User,test.user,Endpoint Engineer,IT,Madrid,ES,SPE_E3,$script:groupA,,,,"
    $script:offboardRow = "Offboard,test.user@contoso.example,Test User,Test,User,test.user,Endpoint Engineer,IT,Madrid,ES,SPE_E3,,SN-001,Wipe,SPE_E3,$script:groupA"

    function New-TestRequestCsv {
        [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'This test helper writes only inside the Pester TestDrive.')]
        param(
            [Parameter(Mandatory = $true)] [string] $Name,
            [Parameter(Mandatory = $true)] [string[]] $Rows
        )

        $path = Join-Path $TestDrive $Name
        @($script:header) + $Rows | Set-Content -LiteralPath $path -Encoding utf8
        return $path
    }
}

Describe 'Get-IntuneToolkitGraphScope' {
    It 'includes the scopes used by the live scripts' {
        $scopes = @(Get-IntuneToolkitGraphScope)
        $scopes | Should -Contain 'User.ReadWrite.All'
        $scopes | Should -Contain 'User.RevokeSessions.All'
        $scopes | Should -Contain 'LicenseAssignment.ReadWrite.All'
        $scopes | Should -Contain 'GroupMember.ReadWrite.All'
        $scopes | Should -Contain 'Organization.Read.All'
        $scopes | Should -Contain 'DeviceManagementManagedDevices.Read.All'
        $scopes | Should -Contain 'DeviceManagementManagedDevices.PrivilegedOperations.All'
    }
}

Describe 'Import-IntuneLifecycleRequest' {
    It 'loads the onboarding sample and normalises semicolon lists' {
        $rows = @(Import-IntuneLifecycleRequest -Path (Join-Path $script:repoRoot 'examples\onboarding.sample.csv'))
        $rows.Count | Should -Be 2
        $rows[0].Action | Should -Be 'Onboard'
        $rows[0].GroupIdList.Count | Should -Be 1
        $rows[1].GroupIdList.Count | Should -Be 2
    }

    It 'loads the offboarding sample' {
        $rows = @(Import-IntuneLifecycleRequest -Path (Join-Path $script:repoRoot 'examples\offboarding.sample.csv'))
        $rows.Count | Should -Be 2
        $rows[0].DeviceAction | Should -Be 'Wipe'
        $rows[1].DeviceAction | Should -Be 'Retire'
    }
}

Describe 'Test-IntuneLifecycleRequest' {
    It 'accepts the onboarding sample' {
        $result = Test-IntuneLifecycleRequest -Path (Join-Path $script:repoRoot 'examples\onboarding.sample.csv') -Action Onboard
        $result.Valid | Should -Be $true
        $result.Rows.Count | Should -Be 2
    }

    It 'accepts the offboarding sample' {
        $result = Test-IntuneLifecycleRequest -Path (Join-Path $script:repoRoot 'examples\offboarding.sample.csv') -Action Offboard
        $result.Valid | Should -Be $true
        $result.Rows.Count | Should -Be 2
    }

    It 'rejects a missing license SKU' {
        $row = $script:onboardRow.Replace('ES,SPE_E3,', 'ES,,')
        $path = New-TestRequestCsv -Name 'missing-license.csv' -Rows @($row)
        $result = Test-IntuneLifecycleRequest -Path $path -Action Onboard
        $result.Valid | Should -Be $false
        ($result.Errors -join "`n") | Should -Match 'LicenseSkuPartNumber is required'
    }

    It 'rejects a missing group ID list' {
        $row = $script:onboardRow.Replace(",$script:groupA,,,,", ',,,,')
        $path = New-TestRequestCsv -Name 'missing-group.csv' -Rows @($row)
        $result = Test-IntuneLifecycleRequest -Path $path -Action Onboard
        $result.Valid | Should -Be $false
        ($result.Errors -join "`n") | Should -Match 'GroupIds must contain at least one'
    }

    It 'rejects a group ID that is not a GUID' {
        $row = $script:onboardRow.Replace($script:groupA, 'not-a-guid')
        $path = New-TestRequestCsv -Name 'bad-group-guid.csv' -Rows @($row)
        $result = Test-IntuneLifecycleRequest -Path $path -Action Onboard
        $result.Valid | Should -Be $false
        ($result.Errors -join "`n") | Should -Match 'not a GUID'
    }

    It 'rejects a malformed UPN' {
        $row = $script:onboardRow.Replace('test.user@contoso.example', 'test.user')
        $path = New-TestRequestCsv -Name 'bad-upn.csv' -Rows @($row)
        $result = Test-IntuneLifecycleRequest -Path $path -Action Onboard
        $result.Valid | Should -Be $false
        ($result.Errors -join "`n") | Should -Match 'email-style UPN'
    }

    It 'rejects duplicate UPNs in the same action' {
        $path = New-TestRequestCsv -Name 'duplicate.csv' -Rows @($script:onboardRow, $script:onboardRow)
        $result = Test-IntuneLifecycleRequest -Path $path -Action Onboard
        $result.Valid | Should -Be $false
        ($result.Errors -join "`n") | Should -Match 'duplicate UserPrincipalName'
    }

    It 'allows one Offboard row per device for the same user' {
        $secondDevice = $script:offboardRow.Replace('SN-001', 'SN-002')
        $path = New-TestRequestCsv -Name 'multi-device.csv' -Rows @($script:offboardRow, $secondDevice)
        $result = Test-IntuneLifecycleRequest -Path $path -Action Offboard
        $result.Valid | Should -Be $true
        $result.Rows.Count | Should -Be 2
    }

    It 'rejects two Offboard rows for the same user and serial' {
        $path = New-TestRequestCsv -Name 'duplicate-offboard.csv' -Rows @($script:offboardRow, $script:offboardRow)
        $result = Test-IntuneLifecycleRequest -Path $path -Action Offboard
        $result.Valid | Should -Be $false
        ($result.Errors -join "`n") | Should -Match 'duplicate Offboard row'
    }

    It 'rejects a missing DeviceAction on an Offboard row' {
        $row = $script:offboardRow.Replace(',SN-001,Wipe,SPE_E3,', ',SN-001,,SPE_E3,')
        $path = New-TestRequestCsv -Name 'missing-device-action.csv' -Rows @($row)
        $result = Test-IntuneLifecycleRequest -Path $path -Action Offboard
        $result.Valid | Should -Be $false
        ($result.Errors -join "`n") | Should -Match 'DeviceAction is required'
    }

    It 'rejects a Retire or Wipe without a device serial' {
        $row = $script:offboardRow.Replace(',SN-001,Wipe,SPE_E3,', ',,Wipe,SPE_E3,')
        $path = New-TestRequestCsv -Name 'missing-serial.csv' -Rows @($row)
        $result = Test-IntuneLifecycleRequest -Path $path -Action Offboard
        $result.Valid | Should -Be $false
        ($result.Errors -join "`n") | Should -Match 'DeviceSerial is required'
    }

    It 'rejects an unsupported DeviceAction' {
        $row = $script:offboardRow.Replace(',SN-001,Wipe,SPE_E3,', ',SN-001,Delete,SPE_E3,')
        $path = New-TestRequestCsv -Name 'bad-device-action.csv' -Rows @($row)
        $result = Test-IntuneLifecycleRequest -Path $path -Action Offboard
        $result.Valid | Should -Be $false
        ($result.Errors -join "`n") | Should -Match 'DeviceAction must be None, Retire, or Wipe'
    }

    It 'warns when a serial is supplied with DeviceAction None' {
        $row = $script:offboardRow.Replace(',SN-001,Wipe,SPE_E3,', ',SN-001,None,SPE_E3,')
        $path = New-TestRequestCsv -Name 'none-with-serial.csv' -Rows @($row)
        $result = Test-IntuneLifecycleRequest -Path $path -Action Offboard
        $result.Valid | Should -Be $true
        ($result.Warnings -join "`n") | Should -Match 'No Intune device action will run'
    }

    It 'rejects an unsupported Action value' {
        $row = $script:offboardRow.Replace('Offboard,test.user', 'Leave,test.user')
        $path = New-TestRequestCsv -Name 'bad-action.csv' -Rows @($row)
        $result = Test-IntuneLifecycleRequest -Path $path -Action Offboard
        $result.Valid | Should -Be $false
        ($result.Errors -join "`n") | Should -Match 'Action must be Onboard or Offboard'
    }

    It 'rejects a file that has no rows for the requested action' {
        $path = New-TestRequestCsv -Name 'wrong-action.csv' -Rows @($script:offboardRow)
        $result = Test-IntuneLifecycleRequest -Path $path -Action Onboard
        $result.Valid | Should -Be $false
        ($result.Errors -join "`n") | Should -Match 'No Onboard rows found'
    }
}

Describe 'Get-IntuneLifecyclePlan' {
    It 'plans onboarding in a safe order' {
        $plan = @(Get-IntuneLifecyclePlan -Path (Join-Path $script:repoRoot 'examples\onboarding.sample.csv') -Action Onboard)
        $plan.Count | Should -Be 2
        $steps = @($plan[0].Steps)
        $steps.Count | Should -Be 6
        $steps[0].Step | Should -Be 'Resolve tenant objects'
        $steps[1].Step | Should -Be 'Create or update Entra user'
        $steps[2].Step | Should -Be 'Assign Intune license'
        $steps[3].Step | Should -Be 'Add Intune scope groups'
        $steps[5].Step | Should -Be 'Verify'
    }

    It 'keeps licenses and groups out of the offboarding start plan' {
        $plan = @(Get-IntuneLifecyclePlan -Path (Join-Path $script:repoRoot 'examples\offboarding.sample.csv') -Action Offboard -Stage Start)
        $text = (@($plan[0].Steps | ForEach-Object { "$($_.Step) $($_.Detail)" }) -join "`n")
        $text | Should -Match 'Block sign-in'
        $text | Should -Match 'Revoke sessions'
        $text | Should -Match 'Queue Intune device action'
        $text | Should -Not -Match 'Remove direct licenses'
        $text | Should -Not -Match 'Remove group memberships'
    }

    It 'includes direct license and group removal in the completion plan' {
        $plan = @(Get-IntuneLifecyclePlan -Path (Join-Path $script:repoRoot 'examples\offboarding.sample.csv') -Action Offboard -Stage Complete)
        $text = (@($plan[0].Steps | ForEach-Object { "$($_.Step) $($_.Detail)" }) -join "`n")
        $text | Should -Match 'Remove direct licenses'
        $text | Should -Match 'Remove group memberships'
        $text | Should -Match 'Leave the record intact'
    }

    It 'throws rather than planning an invalid request' {
        $row = $script:offboardRow.Replace(',SN-001,Wipe,SPE_E3,', ',,Wipe,SPE_E3,')
        $path = New-TestRequestCsv -Name 'invalid-plan.csv' -Rows @($row)
        { Get-IntuneLifecyclePlan -Path $path -Action Offboard -Stage Start } | Should -Throw
    }
}

Describe 'Invoke-IntuneOnboarding with mocked Graph' {
    It 'creates the user, assigns the license, and adds the group' {
        $path = New-TestRequestCsv -Name 'mock-onboard.csv' -Rows @($script:onboardRow)

        Mock -CommandName Get-MgSubscribedSku -ModuleName IntuneToolkit -MockWith {
            [pscustomobject]@{
                SkuId            = '33333333-3333-3333-3333-333333333333'
                SkuPartNumber    = 'SPE_E3'
                CapabilityStatus = 'Enabled'
            }
        }
        Mock -CommandName Get-MgGroup -ModuleName IntuneToolkit -MockWith {
            param($GroupId)
            [pscustomobject]@{
                Id                 = $GroupId
                DisplayName        = 'SG-Intune-Test'
                SecurityEnabled    = $true
                MembershipRule     = $null
                IsAssignableToRole = $false
            }
        }
        Mock -CommandName Get-MgUser -ModuleName IntuneToolkit -MockWith {
            throw 'Request_ResourceNotFound: The requested user does not exist.'
        }
        Mock -CommandName New-MgUser -ModuleName IntuneToolkit -MockWith {
            [pscustomobject]@{
                Id                = '44444444-4444-4444-4444-444444444444'
                UserPrincipalName = 'test.user@contoso.example'
            }
        }
        Mock -CommandName Write-Host -ModuleName IntuneToolkit -MockWith { }
        Mock -CommandName Set-MgUserLicense -ModuleName IntuneToolkit -MockWith {
            [pscustomobject]@{ Id = 'license-return-object' }
        }
        Mock -CommandName New-MgGroupMember -ModuleName IntuneToolkit -MockWith {
            [pscustomobject]@{ Id = 'member-return-object' }
        }

        $results = @(Invoke-IntuneOnboarding -RequestPath $path -Confirm:$false)

        $results.Count | Should -Be 1
        $results[0].Status | Should -Be 'Succeeded'
        Should -Invoke -CommandName New-MgUser -ModuleName IntuneToolkit -Times 1 -Exactly
        Should -Invoke -CommandName Set-MgUserLicense -ModuleName IntuneToolkit -Times 1 -Exactly
        Should -Invoke -CommandName New-MgGroupMember -ModuleName IntuneToolkit -Times 1 -Exactly
    }

    It 'does not silently reactivate a disabled user' {
        $path = New-TestRequestCsv -Name 'mock-onboard-disabled.csv' -Rows @($script:onboardRow)

        Mock -CommandName Get-MgSubscribedSku -ModuleName IntuneToolkit -MockWith {
            [pscustomobject]@{
                SkuId            = '33333333-3333-3333-3333-333333333333'
                SkuPartNumber    = 'SPE_E3'
                CapabilityStatus = 'Enabled'
            }
        }
        Mock -CommandName Get-MgGroup -ModuleName IntuneToolkit -MockWith {
            param($GroupId)
            [pscustomobject]@{
                Id                 = $GroupId
                DisplayName        = 'SG-Intune-Test'
                SecurityEnabled    = $true
                MembershipRule     = $null
                IsAssignableToRole = $false
            }
        }
        Mock -CommandName Get-MgUser -ModuleName IntuneToolkit -MockWith {
            [pscustomobject]@{
                Id               = '44444444-4444-4444-4444-444444444444'
                AccountEnabled   = $false
                AssignedLicenses = @()
            }
        }
        Mock -CommandName Set-MgUserLicense -ModuleName IntuneToolkit -MockWith {
            [pscustomobject]@{ Id = 'license-return-object' }
        }
        Mock -CommandName New-MgGroupMember -ModuleName IntuneToolkit -MockWith {
            [pscustomobject]@{ Id = 'member-return-object' }
        }

        $results = @(Invoke-IntuneOnboarding -RequestPath $path -Confirm:$false)

        $results.Count | Should -Be 1
        $results[0].Status | Should -Be 'Failed'
        $results[0].Error | Should -Match 'disabled'
        Should -Invoke -CommandName Set-MgUserLicense -ModuleName IntuneToolkit -Times 0 -Exactly
        Should -Invoke -CommandName New-MgGroupMember -ModuleName IntuneToolkit -Times 0 -Exactly
    }
}

Describe 'Start-IntuneOffboarding with mocked Graph' {
    It 'blocks the account, revokes sessions, and queues the Retire action' {
        $row = $script:offboardRow.Replace(',SN-001,Wipe,', ',SN-001,Retire,')
        $path = New-TestRequestCsv -Name 'mock-offboard-start.csv' -Rows @($row)

        Mock -CommandName Get-MgUser -ModuleName IntuneToolkit -MockWith {
            [pscustomobject]@{
                Id              = '44444444-4444-4444-4444-444444444444'
                UserPrincipalName = 'test.user@contoso.example'
                AccountEnabled  = $true
                AssignedLicenses = @()
            }
        }
        Mock -CommandName Get-MgDeviceManagementManagedDevice -ModuleName IntuneToolkit -MockWith {
            [pscustomobject]@{
                Id                   = '55555555-5555-5555-5555-555555555555'
                SerialNumber         = 'SN-001'
                managedDeviceOwnerType = 'company'
            }
        }
        Mock -CommandName Update-MgUser -ModuleName IntuneToolkit -MockWith {
            [pscustomobject]@{ Id = 'update-return-object' }
        }
        Mock -CommandName Revoke-MgUserSignInSession -ModuleName IntuneToolkit -MockWith { $true }
        Mock -CommandName Invoke-MgRetireDeviceManagementManagedDevice -ModuleName IntuneToolkit -MockWith { $true }

        $results = @(Start-IntuneOffboarding -RequestPath $path -Confirm:$false)

        $results.Count | Should -Be 1
        $results[0].Status | Should -Be 'Succeeded'
        Should -Invoke -CommandName Update-MgUser -ModuleName IntuneToolkit -Times 1 -Exactly
        Should -Invoke -CommandName Revoke-MgUserSignInSession -ModuleName IntuneToolkit -Times 1 -Exactly
        Should -Invoke -CommandName Invoke-MgRetireDeviceManagementManagedDevice -ModuleName IntuneToolkit -Times 1 -Exactly
    }

    It 'queues a Wipe through the documented v1.0 action' {
        $path = New-TestRequestCsv -Name 'mock-offboard-wipe.csv' -Rows @($script:offboardRow)

        Mock -CommandName Get-MgUser -ModuleName IntuneToolkit -MockWith {
            [pscustomobject]@{
                Id                = '44444444-4444-4444-4444-444444444444'
                UserPrincipalName = 'test.user@contoso.example'
                AccountEnabled    = $true
                AssignedLicenses  = @()
            }
        }
        Mock -CommandName Get-MgDeviceManagementManagedDevice -ModuleName IntuneToolkit -MockWith {
            [pscustomobject]@{
                Id                     = '55555555-5555-5555-5555-555555555555'
                SerialNumber           = 'SN-001'
                managedDeviceOwnerType = 'company'
            }
        }
        Mock -CommandName Update-MgUser -ModuleName IntuneToolkit -MockWith {
            [pscustomobject]@{ Id = 'update-return-object' }
        }
        Mock -CommandName Revoke-MgUserSignInSession -ModuleName IntuneToolkit -MockWith { $true }
        Mock -CommandName Invoke-MgGraphRequest -ModuleName IntuneToolkit -MockWith {
            [pscustomobject]@{ StatusCode = 204 }
        }

        $results = @(Start-IntuneOffboarding -RequestPath $path -Confirm:$false)

        $results.Count | Should -Be 1
        $results[0].Status | Should -Be 'Succeeded'
        Should -Invoke -CommandName Invoke-MgGraphRequest -ModuleName IntuneToolkit -Times 1 -Exactly -ParameterFilter {
            $Method -eq 'POST' -and
            $Uri -like '*/deviceManagement/managedDevices/*/wipe' -and
            $Body.keepEnrollmentData -eq $false -and
            $Body.keepUserData -eq $false
        }
        Should -Invoke -CommandName Update-MgUser -ModuleName IntuneToolkit -Times 1 -Exactly
    }
}

Describe 'Complete-IntuneOffboarding with mocked Graph' {
    It 'removes the listed direct license and group membership after containment' {
        $row = $script:offboardRow.Replace(',SN-001,Wipe,SPE_E3,', ',,None,SPE_E3,')
        $path = New-TestRequestCsv -Name 'mock-offboard-complete.csv' -Rows @($row)

        Mock -CommandName Get-MgUser -ModuleName IntuneToolkit -MockWith {
            [pscustomobject]@{
                Id               = '44444444-4444-4444-4444-444444444444'
                UserPrincipalName = 'test.user@contoso.example'
                AccountEnabled   = $false
                AssignedLicenses = @([pscustomobject]@{ SkuId = '33333333-3333-3333-3333-333333333333' })
            }
        }
        Mock -CommandName Get-MgUserMemberOf -ModuleName IntuneToolkit -MockWith {
            [pscustomobject]@{ Id = $script:groupA }
        }
        Mock -CommandName Get-MgSubscribedSku -ModuleName IntuneToolkit -MockWith {
            [pscustomobject]@{
                SkuId            = '33333333-3333-3333-3333-333333333333'
                SkuPartNumber    = 'SPE_E3'
                CapabilityStatus = 'Enabled'
            }
        }
        Mock -CommandName Get-MgGroup -ModuleName IntuneToolkit -MockWith {
            param($GroupId)
            [pscustomobject]@{
                Id                 = $GroupId
                DisplayName        = 'SG-Intune-Test'
                SecurityEnabled    = $true
                MembershipRule     = $null
                IsAssignableToRole = $false
            }
        }
        Mock -CommandName Set-MgUserLicense -ModuleName IntuneToolkit -MockWith {
            [pscustomobject]@{ Id = 'license-return-object' }
        }
        Mock -CommandName Remove-MgGroupMemberDirectoryObjectByRef -ModuleName IntuneToolkit -MockWith {
            [pscustomobject]@{ Id = 'remove-return-object' }
        }

        $results = @(Complete-IntuneOffboarding -RequestPath $path -Confirm:$false)

        $results.Count | Should -Be 1
        $results[0].Status | Should -Be 'Succeeded'
        Should -Invoke -CommandName Set-MgUserLicense -ModuleName IntuneToolkit -Times 1 -Exactly
        Should -Invoke -CommandName Remove-MgGroupMemberDirectoryObjectByRef -ModuleName IntuneToolkit -Times 1 -Exactly
    }

    It 'refuses to reclaim while the account is still enabled' {
        $row = $script:offboardRow.Replace(',SN-001,Wipe,SPE_E3,', ',,None,SPE_E3,')
        $path = New-TestRequestCsv -Name 'mock-offboard-enabled.csv' -Rows @($row)

        Mock -CommandName Get-MgUser -ModuleName IntuneToolkit -MockWith {
            [pscustomobject]@{
                Id              = '44444444-4444-4444-4444-444444444444'
                AccountEnabled  = $true
                AssignedLicenses = @()
            }
        }
        Mock -CommandName Set-MgUserLicense -ModuleName IntuneToolkit -MockWith {
            [pscustomobject]@{ Id = 'license-return-object' }
        }
        Mock -CommandName Remove-MgGroupMemberDirectoryObjectByRef -ModuleName IntuneToolkit -MockWith {
            [pscustomobject]@{ Id = 'remove-return-object' }
        }

        $results = @(Complete-IntuneOffboarding -RequestPath $path -Confirm:$false)

        $results.Count | Should -Be 1
        $results[0].Status | Should -Be 'Failed'
        $results[0].Error | Should -Match 'still enabled'
        Should -Invoke -CommandName Set-MgUserLicense -ModuleName IntuneToolkit -Times 0 -Exactly
    }

    It 'requires confirmation of a device action' {
        $path = New-TestRequestCsv -Name 'mock-offboard-confirm.csv' -Rows @($script:offboardRow)

        Mock -CommandName Get-MgUser -ModuleName IntuneToolkit -MockWith {
            [pscustomobject]@{
                Id              = '44444444-4444-4444-4444-444444444444'
                AccountEnabled  = $false
                AssignedLicenses = @()
            }
        }

        $results = @(Complete-IntuneOffboarding -RequestPath $path -Confirm:$false)

        $results.Count | Should -Be 1
        $results[0].Status | Should -Be 'Failed'
        $results[0].Error | Should -Match 'has not been confirmed'
    }
}

Describe 'PowerShell source files' {
    It 'parse without syntax errors' {
        $files = @(Get-ChildItem -Path (Join-Path $script:repoRoot 'src'), (Join-Path $script:repoRoot 'scripts') -Filter '*.ps*1' -File -Recurse)
        $files.Count | Should -BeGreaterThan 0
        foreach ($file in $files) {
            $tokens = $null
            $errors = $null
            [void][System.Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$tokens, [ref]$errors)
            $errors.Count | Should -Be 0 -Because "syntax errors in $($file.Name)"
        }
    }
}
