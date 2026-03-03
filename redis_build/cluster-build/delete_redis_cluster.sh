###############################################################################
# Change log.  IG DBA Support
# Script to generate Redis cluster configuration and build cluster
# VERSION Amended     Amended      Description
#   No      By          On
#    1     Srinivas Vadlamudi    17/03/2024   Original
#
#
###############################################################################
#
#  Supporting documentation.
#
###############################################################################
tput bold
echo  ========================================================================================
echo
echo -e " Valiue of PORT should be between 7000 to 7100 "
echo "                     "
echo  For Sentinel port 2 will be prefixed to the PORT and varibale name is SPORT
echo  =========================================================================================
read -ep "Enter Redis port for the cluster  , followed by [ENTER]: "  PORT
#read -ep "Enter Redis Master Host Name in FQDN format , followed by [ENTER]: "  MHOST

export MHOST=$1
export SPORT=2${PORT}
export TEMPLATE_LOC=/opt/projects/redis/redis_build/redis-templates

## shell functions

cluster_clean_up()
{
##stopiing systemd services
systemctl stop redis-$PORT
systemctl stop sentinel-$SPORT
systemctl disable redis-$PORT
systemctl disable sentinel-$SPORT
##cleaning up fiiles
rm /etc/redis/sentinel-$SPORT.conf
rm /etc/redis/redis-$PORT.conf
rm -rf /redis-data/redis-$PORT/db/*
}
### Main block

if [ -f  /etc/redis/redis-$PORT.conf ] || [ -f  /etc/redis/sentinel-$SPORT.conf ]
   then
     cluster_clean_up
   else
      echo "Cluster not running with that Port, can't continue. Please chech details"
   fi
