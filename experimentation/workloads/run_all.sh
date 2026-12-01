 export scriptDir=$(dirname -- "$(readlink -f -- "$BASH_SOURCE")")

bash ${scriptDir}/diff_pricing_experiment.sh

#bash ${scriptDir}/vina_bursty.sh

#bash ${scriptDir}/bash transcode_basic.sh
#bash ${scriptDir}/transcode_greedy.sh
bash ${scriptDir}/transcode_4fold.sh
# To force any running container to be stopped
echo 1 > timeout.txt
mc cp timeout.txt myminio/transcode/utils


bash ${scriptDir}/genomics_conservative.sh
bash ${scriptDir}/genomics_greedy.sh
bash ${scriptDir}/genomics_4fold.sh
# To force any running container to be stopped
echo 1 > timeout.txt
mc cp timeout.txt myminio/genomics/utils



