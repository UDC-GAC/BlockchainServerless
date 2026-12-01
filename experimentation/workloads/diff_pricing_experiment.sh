main() {


#  NUM_RUNS=3
#  for ((run = 1; run <= NUM_RUNS; run++)); do
#    # TRANSCODE (previous experiments)
#    variants=(basic greedy 4fold)
#    prices=(300 600 1200)   # 600 is the default
#    for variant in "${variants[@]}"; do
#        export scriptDir=$(dirname -- "$(readlink -f -- "$BASH_SOURCE")")
#        source "${scriptDir}/transcode_${variant}.sh"
#        prepare
#        for price in "${prices[@]}"; do
#            export RESOURCE_PRICE=$price
#            export exp_name="transcode_${variant}_GRC_${RESOURCE_PRICE}_${run}"
#            setup_exp
#            run_simple_exp
#            sleep 120
#        done
#    done
#  done

  NUM_RUNS=3
  for ((run = 1; run <= NUM_RUNS; run++)); do
    # GENOMICS (previous experiments)
    variants=(conservative greedy 4fold)
    prices=(300 600 1200)   # 600 is the default
    for variant in "${variants[@]}"; do
        export scriptDir=$(dirname -- "$(readlink -f -- "$BASH_SOURCE")")
        source "${scriptDir}/genomics_${variant}.sh"
        prepare
        for price in "${prices[@]}"; do
            export RESOURCE_PRICE=$price
            export exp_name="genomics_${variant}_GRC_${RESOURCE_PRICE}_${run}"
            setup_exp
            run_simple_exp
            sleep 120
        done
    done
  done
}

# Only run main when executed directly, not when sourced
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi

