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
echo -e " Valiue of PORT defaults to 6379 "
echo "                     "
echo  For Sentinel port 2 will be prefixed to the PORT and varibale name is SPORT
echo  =========================================================================================
#read -ep "Enter Redis port for the cluster  , followed by [ENTER]: "  PORT
#read -ep "Enter Redis Master Host Name in FQDN format , followed by [ENTER]: "  MHOST
export PORT=6379
export MHOST=$1
export SPORT=2${PORT}
export TEMPLATE_LOC=/opt/projects/redis/redis_build/redis-templates

## shell functions
cluster_clean_up()
{
##stopiing systemd services
systemctl stop redis-server
systemctl stop redis-sentinel
systemctl disable redis-server
systemctl disable redis-sentinel
##cleaning up fiiles
rm /etc/redis/redis-sentinel.conf
rm /etc/redis/redis-server.conf
rm -rf /var/lib/redis/db/*
rm /etc/redis/users.acl
}

### Main block

if [ -f  /etc/redis/redis-server.conf ] || [ -f  /etc/redis/redis-sentinel.conf ]
   then
     cluster_clean_up
   else
      echo "Cluster not running with that Port, can't continue. Please chech details"
   fi
