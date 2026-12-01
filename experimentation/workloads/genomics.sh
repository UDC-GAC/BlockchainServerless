scriptDir=$(dirname -- "$(readlink -f -- "$BASH_SOURCE")")

function load_staging_data {
  local src_dir="/share/store/jonatan.enes/data/metagenomics/input"
  local dest="myminio/genomics/staging"

  # Files relative to $src_dir
  local files=(
    "Homo_sapiens_assembly38.hss"
    "Homo_sapiens_assembly38.fasta"
    "Homo_sapiens_assembly38.dict"
    "Homo_sapiens_assembly38.fasta.img"
    "RefSeq-release93.catalog.gz"
    "taxdump.tar.gz"
    "sample_processed/13566_5_232_aligned.bam" #Not actually needed?
    "sample_processed/13566_5_232_aligned.bam.sbi" #Not actually needed?
    "sample_processed/13566_5_232.bam" #Not actually needed?
    "sample_processed/13566_5_232_paired.bam"
    "sample_processed/13566_5_232_paired.bam.sbi"
    "sample_processed/13566_5_232_unpaired.bam"
    "sample_processed/13566_5_232_unpaired.bam.sbi"
  )

  local f name rc=0
  for f in "${files[@]}"; do
    name=$(basename "$f")   # sample_processed/ files land flat in staging/

    if mc stat "${dest}/${name}" > /dev/null 2>&1; then
      echo "Skipping ${name}: already present in ${dest}"
      continue
    fi

    if [[ ! -f "${src_dir}/${f}" ]]; then
      echo "ERROR: source file not found: ${src_dir}/${f}" >&2
      rc=1
      continue
    fi

    echo "Uploading ${name}..."
    if ! mc cp "${src_dir}/${f}" "${dest}/${name}"; then
      echo "ERROR: failed to upload ${name}" >&2
      rc=1
    fi
  done

  if [[ $rc -eq 0 ]]; then
    echo "Staging data loaded"
  else
    echo "Staging data loaded with errors" >&2
  fi
  return $rc
}

export exptime=0
function sumtime {
  declare -A serv
  serv["bacteria.1001.1.genomic.fna.gz"]="1332"
  serv["bacteria.1002.1.genomic.fna.gz"]="724"
  serv["bacteria.1003.1.genomic.fna.gz"]="1407"
  serv["bacteria.1004.1.genomic.fna.gz"]="1190"
  serv["bacteria.1005.1.genomic.fna.gz"]="0"
  serv["bacteria.1006.1.genomic.fna.gz"]="0"
  serv["bacteria.1007.1.genomic.fna.gz"]="0"

  declare -A noserv
  noserv["bacteria.1001.1.genomic.fna.gz"]="1252"
  noserv["bacteria.1002.1.genomic.fna.gz"]="610"
  noserv["bacteria.1003.1.genomic.fna.gz"]="1326"
  noserv["bacteria.1004.1.genomic.fna.gz"]="1046"
  noserv["bacteria.1005.1.genomic.fna.gz"]="0"
  noserv["bacteria.1006.1.genomic.fna.gz"]="0"
  noserv["bacteria.1007.1.genomic.fna.gz"]="0"

  if [[ ${test_type} == "serv" ]];
  then
    exptime=$(echo "${exptime} + ${serv["$1"]}" | bc)
  elif [[ ${test_type} == "noserv" ]]; then
    exptime=$(echo "${exptime} + ${noserv["$1"]}" | bc)
  fi
}

function set-cont-template-cpu-current {
  set-cont-template-cpu-current-to-halfmax
}

function generate_load_sample {
  mycopy /share/store/jonatan.enes/data/metagenomics/input/$1 "input"
  sumtime "$1"
}

function configure_rules {
  myecho "Configuring Rules"
  apptainer exec instance://sc bash ServerlessContainers/scripts/orchestrator/Rules/change_amount.sh default CpuRescaleUp 250
  apptainer exec instance://sc bash ServerlessContainers/scripts/orchestrator/Rules/change_events_amount.sh default CpuRescaleDown down 6 # default is 6
  apptainer exec instance://sc bash ServerlessContainers/scripts/orchestrator/Guardian/set_event_timeout.sh 80 # default is 80
}

function gen_load1 {
  generate_load_sample "bacteria.1001.1.genomic.fna.gz"
  generate_load_sample "bacteria.1002.1.genomic.fna.gz"
  generate_load_sample "bacteria.1003.1.genomic.fna.gz"
  #generate_load_sample "bacteria.1004.1.genomic.fna.gz"
}

function gen_load_long {
  generate_load_sample "bacteria.1001.1.genomic.fna.gz"
  generate_load_sample "bacteria.1002.1.genomic.fna.gz"
  generate_load_sample "bacteria.1003.1.genomic.fna.gz"
  generate_load_sample "bacteria.1004.1.genomic.fna.gz"
  generate_load_sample "bacteria.1005.1.genomic.fna.gz"
  generate_load_sample "bacteria.1006.1.genomic.fna.gz"
}

function generate_load {
  export exptime=0
  gen_load1
  wait_experiment "1.25"
}

export scriptDir=$(dirname -- "$(readlink -f -- "$BASH_SOURCE")")

export LOAD_NAME="genomics"

source ${scriptDir}/common.sh

export CONT_MAX_CPU=1200
export CONT_BOUNDARY_CPU=75
export LOAD_BUCKET="myminio/${LOAD_NAME}"
export TIMEOUT=25
export MIN_BALANCE=8
export TIMEOUT=120
export START_CREDIT=20
export MAX_DEBT="-3"