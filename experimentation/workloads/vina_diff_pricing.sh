scriptDir=$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")
export scriptDir
source "${scriptDir}/vina_bursty.sh"

function generate_load {
    tick_time=300
    tick=0
    echo "Launching subprocess to send funds every 660 seconds"
    periodic_fund_management_background 660 &
    worker_pid=$!

    generate_task "14" "long" "medium"
    generate_task "04" "long" "short"
    generate_task "03" "medium" "short"
    generate_task "14" "long" "long"
    generate_task "04" "short" "short"
    generate_task "05" "long" "short"
    generate_task "03" "short" "medium"
    generate_task "04" "medium" "short"
    generate_task "17" "long" "long"
    generate_task "04" "long" "short"
    generate_task "04" "short" "medium"
    generate_task "05" "medium" "long"
    generate_task "03" "medium" "long"
    generate_task "06" "medium" "long"
    generate_task "04" "medium" "medium"
    generate_task "06" "medium" "long"
    generate_task "03" "medium" "medium"
    generate_task "07" "long" "medium"
    generate_task "08" "long" "short"
    generate_task "06" "long" "short"
    generate_task "08" "short" "medium"
    generate_task "05" "long" "short"
    generate_task "08" "medium" "short"
    generate_task "04" "long" "short"
    tick_away
    tick_away
    tick_away
    tick_away
    tick_away
    tick_away
    tick_away
    tick_away

    kill "$worker_pid"        # ask it to stop (sends SIGTERM)
    wait "$worker_pid" 2>/dev/null

}

main() {
  prepare

  NUM_RUNS=3
  for ((run = 1; run <= NUM_RUNS; run++)); do

    for price in 200 600 1000; do
        for funds in "5" "3" "1"; do
            export FUNDING_POLICY="send"
            export RESOURCE_PRICE="${price}"
            export TICK_FUNDS_AMOUNT="${funds}"
            export exp_name="vina_diff_pricing_${price}_${funds}_${run}"

            echo "Running ${exp_name}"
            setup_exp
            empty_bucket
            signal_exp "start"
            run_serv_acct
            signal_exp "end"

            sleep 100
        done
    done

    export exp_name="vina_diff_pricing_baseline_${run}"
    setup_exp
    empty_bucket
    signal_exp "start"
    run_noserv_noacct
    signal_exp "end"
  done
}

# Only run main when executed directly, not when sourced
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi