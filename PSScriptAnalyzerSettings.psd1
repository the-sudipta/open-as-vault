@{
    # Rules turned off on purpose:
    #  - WriteHost:      the installers print colored, friendly output for people.
    #  - SingularNouns:  names like Get-OpenVaultIds read better in plural.
    #  - ShouldProcess:  the scripts are not cmdlets; they never run with -WhatIf.
    #  - UnusedParameter: script-level switches are read inside helper functions.
    ExcludeRules = @(
        'PSAvoidUsingWriteHost',
        'PSUseSingularNouns',
        'PSUseShouldProcessForStateChangingFunctions',
        'PSReviewUnusedParameter'
    )
}
