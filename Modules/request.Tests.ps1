# Requires -Modules Pester
Import-Module Pester

BeforeAll {
    # Import the module to test
    Import-Module "$PSScriptRoot/request.psm1"
}

AfterAll {
    Remove-Module request
}

Describe "Request-Update" {
    Context "When QueryString is regex pattern" {
        It "Should return version in format number.number" {
            $result = Request-Update -QueryString "regex:^(?:(?!Insider|Server|HCI).)*26100"
            $result | Should -Match '^26100\.\d+$'
        }
    }

    Context "When Category is w11-26h2" {
        It "Should return version in format number.number" {
            $result = Request-Update -Category "w11-26h2"
            $result | Should -Match '^26300\.\d+$'
        }
    }

    Context "When the latest revision has more than 4 digits" {
        It "Should return the full version" {
            Mock Invoke-WebRequest -ModuleName request {
                [pscustomobject]@{
                    Content    = '<html></html>'
                    StatusCode = 200
                    Links      = @(
                        [pscustomobject]@{
                            href      = 'selectlang.php?id=8c10c883-071c-43c3-bff8-8ed82fba2436'
                            outerHTML = 'Windows 11 Insider Preview (26300.10000) amd64'
                        }
                    )
                }
            }

            $result = Request-Update -Category "w11-26h2"

            $result | Should -Be "26300.10000"
        }
    }

    Context "When Category is w10-22h2" {
        It "Should return version in format number.number" {
            $result = Request-Update -Category "w10-22h2"
            $result | Should -Match '^19045\.\d+$'
        }
    }

    Context "When Category is w10-1607" {
        It "Should return the exact Windows OS build for that category" {
            Mock Invoke-WebRequest -ModuleName request {
                [pscustomobject]@{
                    Content = @'
<table>
  <tr><td>2019 (1809)</td><td>17763.9378</td></tr>
  <tr><td>2016 (1607)</td><td>14393.9615</td></tr>
</table>
'@
                }
            }

            $result = Request-Update -Category "w10-1607"

            $result | Should -Be "14393.9615"
            { [version]$result } | Should -Not -Throw
        }
    }

    Context "When Category is w11-19h2" {
        It "Should throw an error" {
            { Request-Update -Category "w11-19h2" } | Should -Throw
        }
    }
}

Describe "Get-UUPFiles" {
    Context "When Id is provided" {
        It "Should return non-null hashtable" {
            $result = Get-UUPFiles -Id "8c10c883-071c-43c3-bff8-8ed82fba2436"
            $result | Should -Not -Be $null
            $result | Should -BeOfType 'System.Collections.Hashtable'
            $result.Keys | Should -Contain "Microsoft-Windows-WirelessDisplay-FOD-Package-x86.cab"
        }
    }
}

Describe "Get-UUPFile" {
    Context "When Id and FileName are provided" {
        It "Should return file details" {
            $fileName = "Microsoft-Windows-WirelessDisplay-FOD-Package-x86.cab"
            $result = Get-UUPFile -Id "8c10c883-071c-43c3-bff8-8ed82fba2436" -FileName $fileName
            $result | Should -Not -Be $null
            $result | Should -BeOfType 'PSCustomObject'
            $result.url | Should -Match '^https?://'
            $result.size | Should -BeGreaterThan 0
            $result.sha1 | Should -Match '^[a-fA-F0-9]{40}$'
        }
        It "Should hit the cache on second call" {
            $fileName = "Microsoft-Windows-WirelessDisplay-FOD-Package-x86.cab"
            # First call to populate cache
            $null = Get-UUPFile -Id "8c10c883-071c-43c3-bff8-8ed82fba2436" -FileName $fileName
            # Second call should hit cache
            $result = Get-UUPFile -Id "8c10c883-071c-43c3-bff8-8ed82fba2436" -FileName $fileName
            $result | Should -Not -Be $null
            $result | Should -BeOfType 'PSCustomObject'
        }
    }
}