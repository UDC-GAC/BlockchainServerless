scriptDir=$(dirname -- "$(readlink -f -- "$BASH_SOURCE")")

prepare (){
    export scriptDir=$(dirname -- "$(readlink -f -- "$BASH_SOURCE")")
    source ${scriptDir}/genomics.sh

    export POLICY="conservative"
}

main() {
  prepare

  export exp_name="genomics_4fold_5"
  setup_exp
  run_4_fold_exp
  sleep 120
#
#  export exp_name="genomics_4fold_2"
#  setup_exp
#  run_4_fold_exp
#  sleep 120
#
#  export exp_name="genomics_4fold_3"
#  setup_exp
#  run_4_fold_exp
#  sleep 120
#
#  export exp_name="genomics_4fold_4"
#  setup_exp
#  run_4_fold_exp
#  sleep 120
}

# Only run main when executed directly, not when sourced
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi