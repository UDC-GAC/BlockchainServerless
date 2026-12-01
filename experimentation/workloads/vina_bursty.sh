scriptDir=$(dirname -- "$(readlink -f -- "$BASH_SOURCE")")

function load_staging_data {
   #mc cp /share/store/jonatan.enes/data/vina/1iep_receptor.pdbqt myminio/vina/staging/
   myecho "This load does not load anything in staging dir"
}

function generate_task {
    add_funds() {
        local amount="$1"
        TASK_FUNDS=$(awk -v a="${TASK_FUNDS}" -v b="${amount}" 'BEGIN { print a + b }')
    }
    TASK_FUNDS=0

    local ligand_num="$1"
    local serial="$2"    # short | medium | large  -> npts
    local parallel="$3"  # short | medium | large  -> exhaustiveness

    local npts exh

    case "${serial}" in
        short)  npts=80;  add_funds 0.1 ;;
        medium) npts=100; add_funds 0.3 ;;
        long)   npts=128; add_funds 0.4 ;;
        *)
            echo "Unknown serial: ${serial}" >&2
            return 1
            ;;
    esac

    case "${parallel}" in
        short)  exh=32; add_funds 0.12 ;;
        medium) exh=64; add_funds 0.25 ;;
        long)  exh=128; add_funds 0.5 ;;
        *)
            echo "Unknown parallel: ${parallel}" >&2
            return 1
            ;;
    esac

    data_path="BlockchainServerless/usage/tasks/vina/"
    echo "EXH=$exh" > ${data_path}/vina_docking_$1/config.env
    echo "NPTS=$npts" >> ${data_path}/vina_docking_$1/config.env
    zipfolder="${data_path}/vina_docking_$1"
    zipfile="vina_docking_$1_$exh.$npts.zip"
    (cd "$zipfolder" && zip -j -r "../$zipfile" .)
    mycopy ${data_path}/$zipfile "input"

    if [[ ${FUNDING_POLICY} == "pertask" ]]; then
        myecho "Sending ${TASK_FUNDS} for this task"
        send_credit "${TASK_FUNDS}" &
    fi

}

cleanup() {
    echo "Killing started children subprocesses"
    kill $(jobs -p) 2>/dev/null
}
trap cleanup EXIT

function periodic_fund_management_background {
    poll_time=$1
    myecho "Subprocess here, will send funds every ${poll_time} seconds"
    while true; do
      if [[ ${FUNDING_POLICY} == "send" ]]; then
        myecho "Sending ${TICK_FUNDS_AMOUNT} GRC every ${poll_time} seconds"
        send_credit "${TICK_FUNDS_AMOUNT}"
      elif [[ ${FUNDING_POLICY} == "topup" ]]; then
        myecho "Topping up to ${TICK_FUNDS_AMOUNT} GRC every ${poll_time} seconds"
        top_up_user_credit "${TICK_FUNDS_AMOUNT}"
      elif [[ ${FUNDING_POLICY} == "pertask" ]]; then
        myecho "Funds are send for each task, so this daemon will send nothing (0) GRC every ${poll_time} seconds"
      else
        myecho "No funding policy was selected, no funds sent"
      fi
      sleep "${poll_time}"
    done
  }

function tick_away {
    myecho "Tick ${tick} || Sleeping ${tick_time} seconds"
    sleep "${tick_time}"
    (( tick++ ))
  }

function generate_load {
    tick_time=300
    tick=0
    periodic_fund_management_background 660 &
    worker_pid=$!

    generate_task "14" "long" "medium"
    generate_task "04" "long" "short"
    generate_task "03" "medium" "short"
    generate_task "14" "long" "long"
    tick_away
    tick_away
    tick_away
    generate_task "04" "short" "short"
    generate_task "05" "long" "short"
    generate_task "03" "short" "medium"
    generate_task "04" "medium" "short"
    generate_task "17" "long" "long"
    tick_away
    tick_away

    generate_task "04" "long" "short"
    generate_task "04" "short" "medium"
    generate_task "05" "medium" "long"
    generate_task "03" "medium" "long"
    generate_task "06" "medium" "long"
    generate_task "04" "medium" "medium"
    tick_away
    generate_task "06" "medium" "long"
    generate_task "03" "medium" "medium"
    generate_task "07" "long" "medium"
    tick_away
    tick_away
    tick_away

    generate_task "08" "long" "short"
    generate_task "06" "long" "short"
    generate_task "08" "short" "medium"
    tick_away
    tick_away
    generate_task "05" "long" "short"
    generate_task "08" "medium" "short"
    generate_task "04" "long" "short"
    tick_away
    tick_away

    kill "$worker_pid"        # ask it to stop (sends SIGTERM)
    wait "$worker_pid" 2>/dev/null

}

function configure_rules {
  myecho "Configuring Rules"
  apptainer exec instance://sc bash ServerlessContainers/scripts/orchestrator/Rules/change_amount.sh default CpuRescaleUp 600
  apptainer exec instance://sc bash ServerlessContainers/scripts/orchestrator/Rules/change_events_amount.sh default CpuRescaleDown down 6 # previous was 6
  apptainer exec instance://sc bash ServerlessContainers/scripts/orchestrator/Rules/change_events_amount.sh default CpuRescaleDown up 0
  apptainer exec instance://sc bash ServerlessContainers/scripts/orchestrator/Rules/change_events_amount.sh default CpuRescaleUp down 6
  apptainer exec instance://sc bash ServerlessContainers/scripts/orchestrator/Rules/change_events_amount.sh default CpuRescaleUp up 2
  apptainer exec instance://sc bash ServerlessContainers/scripts/orchestrator/Guardian/set_event_timeout.sh 60
}

function set-cont-template-cpu-current {
    case "${startup_resources}" in
        min) set-cont-template-cpu-current-to-min;;
        halfmax) set-cont-template-cpu-current-to-halfmax;;
        max) set-cont-template-cpu-current-to-max;;
    esac
}

prepare (){
  export scriptDir=$(dirname -- "$(readlink -f -- "$BASH_SOURCE")")
  export LOAD_NAME="vina"
  source ${scriptDir}/common.sh
  export CONT_MAX_CPU=1800
  export CONT_BOUNDARY_CPU=100
  export LOAD_BUCKET="myminio/${LOAD_NAME}"
  export TIMEOUT=10
  export MIN_BALANCE="0"
  export MAX_DEBT="-0.5"
  export START_CREDIT=1
  export POLICY="greedy"
  export RESOURCE_PRICE=600
  export startup_resources="halfmax"
}

main() {
  prepare

  NUM_RUNS=3

  TICK_FUNDS_AMOUNT=3
  FUNDING_POLICY="send"
  for ((run = 2; run <= NUM_RUNS; run++)); do
      export exp_name="vina_bursty_send_${run}"
      setup_exp
      empty_bucket
      signal_exp "start"
      run_serv_acct
      signal_exp "end"
      sleep 160
  done

  TICK_FUNDS_AMOUNT=5 # In THIS CASE SERVES AS AMOUNT TO TOPUP
  FUNDING_POLICY="topup"
  for ((run = 1; run <= NUM_RUNS; run++)); do
    export exp_name="vina_bursty_topup_${run}"
    setup_exp
    empty_bucket
    signal_exp "start"
    run_serv_acct
    signal_exp "end"
    sleep 160
  done

  FUNDING_POLICY="pertask"
  for ((run = 1; run <= NUM_RUNS; run++)); do
    export exp_name="vina_bursty_pertask_${run}"
    setup_exp
    empty_bucket
    signal_exp "start"
    run_serv_acct
    signal_exp "end"
    sleep 160
  done

  for ((run = 1; run <= NUM_RUNS; run++)); do
    export exp_name="vina_bursty_baseline_${run}"
    setup_exp
    empty_bucket
    signal_exp "start"
    run_noserv_noacct
    signal_exp "end"
    sleep 160
  done
}

# Only run main when executed directly, not when sourced
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi