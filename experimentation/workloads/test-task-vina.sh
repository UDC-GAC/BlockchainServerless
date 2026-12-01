scriptDir=$(dirname -- "$(readlink -f -- "$BASH_SOURCE")")

function load_staging_data {
   myecho "This load does not load anything in staging dir"
}

function generate_task {
    local ligand_num="$1"
    local serial="$2"    # short | medium | large  -> npts
    local parallel="$3"  # short | medium | large  -> exhaustiveness

    local npts exh

    case "${serial}" in
        short)  npts=80  ;;
        medium) npts=100 ;;
        long)  npts=128 ;;
    esac

    case "${parallel}" in
        short)  exh=32  ;;
        medium) exh=64  ;;
        long)  exh=128 ;;
    esac

    data_path="BlockchainServerless/usage/tasks/vina/"
    echo "EXH=$exh" > ${data_path}/vina_docking_$1/config.env
    echo "NPTS=$npts" >> ${data_path}/vina_docking_$1/config.env
    zipfolder="${data_path}/vina_docking_$1"
    zipfile="vina_docking_$1_$exh.$npts.zip"
    (cd "$zipfolder" && zip -j -r "../$zipfile" .)
    mycopy ${data_path}/$zipfile "input"
}

function generate_load {
    tick_time=300
    tick=0

    generate_task "14" "long" "medium"
    generate_task "04" "long" "short"
    send_credit 5
    sleep 120

    generate_task "03" "medium" "short"
    generate_task "14" "long" "long"
}

function configure_rules {
  myecho "Configuring Rules"
  apptainer exec instance://sc bash ServerlessContainers/scripts/orchestrator/Rules/change_amount.sh default CpuRescaleUp 600
  apptainer exec instance://sc bash ServerlessContainers/scripts/orchestrator/Rules/change_events_amount.sh default CpuRescaleDown down 6
  apptainer exec instance://sc bash ServerlessContainers/scripts/orchestrator/Rules/change_events_amount.sh default CpuRescaleDown up 1
  apptainer exec instance://sc bash ServerlessContainers/scripts/orchestrator/Rules/change_events_amount.sh default CpuRescaleUp down 10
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

export -f generate_load
export -f load_staging_data
export -f configure_rules

export scriptDir=$(dirname -- "$(readlink -f -- "$BASH_SOURCE")")
source ${scriptDir}/common.sh

export CONT_MAX_CPU=600
export CONT_BOUNDARY_CPU=50
export LOAD_NAME="vina"
export LOAD_BUCKET="myminio/${LOAD_NAME}"
export TIMEOUT=10

export VINA_LIGAND_NUM="01"
export MIN_BALANCE="0"
export MAX_DEBT="-0.5"
export START_CREDIT=2
export POLICY="greedy"
export exp_name="check_task_vina"
setup_exp
run_simple_exp
