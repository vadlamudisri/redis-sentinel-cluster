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
if [[ $# != 3 ]] ; then
    tput bold
    echo "Usage: build_redis_cluster.sh MASTERHOST PASSWORD APPNAME"
    exit 0
fi

APP=$3
ENV=`cat /etc/igenvironment`
export MASTER=`echo ${APP}-${ENV}-master`
echo $MASTER
#export PORT=`shuf -i 7000-7100 -n 1`
export MHOST=$1
export PASSWD=$2
export SPORT=2${PORT}
#export PASSWD=`openssl rand -base64 20`
#export PASSWD=`cat /dev/urandom | tr -dc '[:alpha:]' | fold -w ${1:-20} | head -n 1`
export LHOST=`hostname`
export TEMPLATE_LOC=/opt/projects/redis/redis_build/redis-templates

## shell functions

generate_redis_conf ()
{

MNT=$(findmnt /redis-data|grep -v TARGET|awk '{print $1}')
if  [ "$MNT"  ==  "/redis-data" ]
   then
	mkdir -p  /redis-data/redis-$PORT/db
	chown redis:redis /redis-data/redis-$PORT/db

	cp ${TEMPLATE_LOC}/redis-PORT.conf /tmp/redis-$PORT.conf
	echo "pidfile \""/etc/redis/redis-${PORT}.pid"\"" >> /tmp/redis-$PORT.conf
	echo "logfile \""/var/ig/logs/redis/redis-$PORT.log"\"" >> /tmp/redis-$PORT.conf
	echo "port $PORT" >> /tmp/redis-$PORT.conf
	echo "dir "/redis-data/redis-$PORT/db"" >> /tmp/redis-$PORT.conf
	echo "requirepass \""$PASSWD"\"" >> /tmp/redis-$PORT.conf
	echo "masterauth \""$PASSWD"\"" >> /tmp/redis-$PORT.conf
	echo "replica-announce-ip \"$LHOST\"" >> /tmp/redis-$PORT.conf
	echo /tmp/redis-$PORT.conf
	cp /tmp/redis-$PORT.conf /etc/redis/redis-$PORT.conf
	chown redis:redis /etc/redis/redis-$PORT.conf
	chmod 640 /etc/redis/redis-$PORT.conf
   else

	mkdir -p  /var/lib/redis-$PORT/db
	chown redis:redis /var/lib/redis-$PORT/db

	cp ${TEMPLATE_LOC}/redis-PORT.conf /tmp/redis-$PORT.conf
	echo "pidfile \""/etc/redis/redis-${PORT}.pid"\"" >> /tmp/redis-$PORT.conf
	echo "logfile \""/var/ig/logs/redis/redis-$PORT.log"\"" >> /tmp/redis-$PORT.conf
	echo "port $PORT" >> /tmp/redis-$PORT.conf
	echo "dir "/var/lib/redis-$PORT/db"" >> /tmp/redis-$PORT.conf
	echo "requirepass \""$PASSWD"\"" >> /tmp/redis-$PORT.conf
	echo "masterauth \""$PASSWD"\"" >> /tmp/redis-$PORT.conf
	echo "replica-announce-ip \"$LHOST\"" >> /tmp/redis-$PORT.conf
	echo /tmp/redis-$PORT.conf
	cp /tmp/redis-$PORT.conf /etc/redis/redis-$PORT.conf
	chown redis:redis /etc/redis/redis-$PORT.conf
	chmod 644 /etc/redis/redis-$PORT.conf
fi
}

generate_redis_service()
{
cp ${TEMPLATE_LOC}/redis-PORT.service /tmp/redis-$PORT.service
sed -i -e "s/PORT/$PORT/g" /tmp/redis-$PORT.service
echo /tmp/redis-$PORT.service
cp /tmp/redis-$PORT.service /etc/systemd/system/redis-$PORT.service
chmod 644 /etc/systemd/system/redis-$PORT.service
chown redis:redis /etc/systemd/system/redis-$PORT.service
}

generate_sentinel_service()
{
mkdir -p /var/run/redis
chown redis:redis /var/run/redis
cp ${TEMPLATE_LOC}/sentinel-SPORT.service /tmp/sentinel-$SPORT.service
sed -i -e "s/SPORT/$SPORT/g" /tmp/sentinel-$SPORT.service
cp /tmp/sentinel-$SPORT.service  /etc/systemd/system/sentinel-$SPORT.service
chmod 644 /etc/systemd/system/sentinel-$SPORT.service
chown redis:redis /etc/systemd/system/sentinel-$SPORT.service
echo /tmp/sentinel-$SPORT.service
}

generate_sentinel_conf()
{
cp ${TEMPLATE_LOC}/sentinel-SPORT.conf /tmp/sentinel-$SPORT.conf
sed -i -e "s/SPORT/$SPORT/g" /tmp/sentinel-$SPORT.conf
sed -i -e "s/PORT/$PORT/g" /tmp/sentinel-$SPORT.conf
sed -i -e "s/MHOST/$MHOST/g" /tmp/sentinel-$SPORT.conf
sed -i -e "s/LHOST/$LHOST/g" /tmp/sentinel-$SPORT.conf
sed -i -e "s/PASSWD/$PASSWD/g" /tmp/sentinel-$SPORT.conf
sed -i -e "s/MASTER/$MASTER/g" /tmp/sentinel-$SPORT.conf
echo /tmp/sentinel-$SPORT.conf
cp /tmp/sentinel-$SPORT.conf /etc/redis/sentinel-$SPORT.conf
chown redis:redis /etc/redis/sentinel-$SPORT.conf
chmod 640 /etc/redis/sentinel-$SPORT.conf
}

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
      echo "Port in use, can't continue. Please choose different port"
   else
      generate_redis_conf
      generate_redis_service
      generate_sentinel_service
      generate_sentinel_conf
      echo Redis port --> $PORT > /tmp/redis-build.txt
      echo Sentinel port --> $SPORT >> /tmp/redis-build.txt
      if [ "$MHOST" !=  "$LHOST" ];
      then
        echo replicaof $MHOST $PORT >> /etc/redis/redis-$PORT.conf
      else
        echo  "Node is Master.So, not adding replicaof parameter"
      fi
      systemctl daemon-reload
      systemctl enable redis-$PORT
      systemctl enable sentinel-$SPORT
      systemctl start redis-$PORT
      systemctl start sentinel-$SPORT
      systemctl status redis-$PORT
      systemctl status sentinel-$SPORT
   fi
