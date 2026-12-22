*** Settings ***
Documentation     Shared setup for the Nano settlement suite: the Mixer, the
...               two Racks of examples/scenarios/nano_settlement.yaml, and the
...               ISO 8583 spec it names, uploaded through the Mixer API.
Library           fluxrigLibrary
Library           ConductorLibrary
Library           OperatingSystem
Library           Collections

*** Variables ***
${PORT_OFFSET}      %{FLUXRIG_TEST_PORT_OFFSET=0}
${MIXER_PORT}       ${{ str(8090 + int($PORT_OFFSET)) }}
${TERMINALS_PORT}   8584
${NODE_PORT}        7076
${EXAMPLES}         ${EMPTY}
${WORK_DIR}         ${EMPTY}

*** Keywords ***
Start Nano Platform
    [Arguments]    ${suite_dir}
    Force Cleanup Environment
    ${wd}=    Setup Workspace    ${suite_dir}    output_dir=${OUTPUT_DIR}
    Set Suite Variable    ${WORK_DIR}    ${wd}
    ${examples}=    Normalize Path    ${suite_dir}/../../../../examples
    Set Suite Variable    ${EXAMPLES}    ${examples}

    Generate Cluster Key    work_dir=${WORK_DIR}/mixer
    Start Mixer    config_file=${suite_dir}/configs/mixer/mixer.toml    work_dir=${WORK_DIR}/mixer    alias=mixer
    Wait For Healthy    port=${MIXER_PORT}
    Upload Spec    ${MIXER_PORT}    ${EXAMPLES}/specs/iso8583-v87-ascii.yaml

    FOR    ${r}    IN    switch    node
        Start Rack    config_file=${suite_dir}/configs/racks/${r}.toml    work_dir=${WORK_DIR}/${r}    mixer_home=${WORK_DIR}/mixer    alias=rack-${r}
        Wait For Rack Registration    mixer_port=${MIXER_PORT}    rack_name=rack-${r}
    END

    Import Scenario    mixer_port=${MIXER_PORT}    file_path=${EXAMPLES}/scenarios/nano_settlement.yaml
    Wait For Port    port=${NODE_PORT}    timeout=30
    Wait For Port    port=${TERMINALS_PORT}    timeout=30

Pay At The Terminal
    [Documentation]    Sends one 0200 sale and returns the report of the terminal.
    [Arguments]    ${stan}    ${amount}
    ${report}=    Run Auth Terminal    127.0.0.1:${TERMINALS_PORT}
    ...    ${EXAMPLES}/specs/iso8583-v87-ascii.yaml    ${WORK_DIR}/sale_${stan}.json
    ...    mti=0200    proc_code=000000    amount=${amount}    currency=840
    ...    merchant_id=MERCHANT0000001    terminal_id=TERM0001    stan=${stan}    rrn=auto
    ...    expect_mti=0210
    RETURN    ${report}

Response Code Should Be
    [Documentation]    The terminal got exactly one 0210, with this DE 39.
    [Arguments]    ${report}    ${de39}
    ${codes}=    Get From Dictionary    ${report}    by_de39
    Should Be Equal As Integers    ${report}[total]    1    msg=the terminal sent ${report}[total] requests
    Should Be Equal As Integers    ${report}[ok]    1    msg=no 0210 came back: ${report}
    Dictionary Should Contain Key    ${codes}    ${de39}    msg=the 0210 had DE 39 ${codes}, not ${de39}

Stop Nano Platform
    Stop All Processes
