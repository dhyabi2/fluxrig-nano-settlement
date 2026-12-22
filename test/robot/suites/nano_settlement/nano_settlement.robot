*** Settings ***
Documentation     A card sale paid in Nano (XNO), confirmed on the operator's
...               account, run from examples/scenarios/nano_settlement.yaml.
...
...               A terminal sends a 0200. The switch prices the sale in raw
...               (amount x quote x 10^24 + STAN), asks the simulated Nano node
...               whether that exact amount is receivable on the operator's
...               account, and answers with a 0210.
Resource          nano_settlement.resource
Suite Setup       Start Nano Platform    ${CURDIR}
Suite Teardown    Stop Nano Platform

*** Variables ***
# 42.50 and 10.00 USD in minor units. At the default quote of 1250 micro-XNO
# per cent, 42.50 is 5312500 micro-XNO.
${PRICE_42_50}      000000004250
${PRICE_10_00}      000000001000

*** Test Cases ***
A Sale Paid With The Exact Amount Gets 00
    [Documentation]    The node holds a receivable block of exactly the price
    ...                for STAN 000201.
    ${report}=    Pay At The Terminal    000201    ${PRICE_42_50}
    Response Code Should Be    ${report}    00

A Sale Paid One Raw Short Gets 05
    [Documentation]    The block for STAN 000203 is 1 raw below the price, so
    ...                the node lists it under no threshold that matches it.
    ${report}=    Pay At The Terminal    000203    ${PRICE_10_00}
    Response Code Should Be    ${report}    05

One Payment Does Not Confirm Two Sales Of The Same Price
    [Documentation]    Same amount as the first case, another STAN: its price
    ...                differs in the last raw digits, and nobody paid it.
    ${report}=    Pay At The Terminal    000204    ${PRICE_42_50}
    Response Code Should Be    ${report}    05

A Node That Cannot Be Asked Gets 91
    [Documentation]    With rack-node gone the http call fails, and the switch
    ...                answers 91. This case stops rack-node, so it runs last.
    Stop Process    rack-node
    Wait Until Keyword Succeeds    30s    500ms    Port Should Be Closed    ${NODE_PORT}
    ${report}=    Pay At The Terminal    000201    ${PRICE_42_50}
    Response Code Should Be    ${report}    91

*** Keywords ***
Port Should Be Closed
    [Arguments]    ${port}
    ${rc}=    Run And Return Rc    nc -z 127.0.0.1 ${port}
    Should Not Be Equal As Integers    ${rc}    0
