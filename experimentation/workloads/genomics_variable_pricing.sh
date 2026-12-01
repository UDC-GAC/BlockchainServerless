scriptDir=$(dirname -- "$(readlink -f -- "$BASH_SOURCE")")
export scriptDir=$(dirname -- "$(readlink -f -- "$BASH_SOURCE")")
source ${scriptDir}/genomics.sh

prepare (){
    export POLICY="greedy"
}

function gen_load1 {
  export exptime=0
  export RESOURCE_PRICE=600
  set_pricing
  generate_load_sample "bacteria.1001.1.genomic.fna.gz"
  generate_load_sample "bacteria.1002.1.genomic.fna.gz"
  generate_load_sample "bacteria.1003.1.genomic.fna.gz"
  wait_experiment "0.35"
  export RESOURCE_PRICE=1200
  set_pricing
  #generate_load_sample "bacteria.1004.1.genomic.fna.gz"
  wait_experiment "0.70"

  #wait_experiment "1.25"
}

main() {
  prepare

  export exp_name="genomics_var_pricing_1"
  setup_exp
  run_simple_exp
  sleep 120
}

# Only run main when executed directly, not when sourced
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
