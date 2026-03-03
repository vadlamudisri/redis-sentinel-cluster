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
    echo "Usage: build_default_redis.sh MASTERHOST PASSWORD APPNAME"
    exit 0
fi

APP=$3
ENV=`cat /etc/igenvironment`
export MASTER=`echo ${APP}-${ENV}-master`
echo $MASTER
export PORT=6379
export MHOST=$1
export PASSWD=$2
export SPORT=2${PORT}
export LHOST=`hostname`
export TEMPLATE_LOC=/opt/projects/redis/redis_build/redis-default-templates
REDIS_CLI=/usr/bin/redis-cli

## shell functions

generate_redis_conf ()
{
	cp ${TEMPLATE_LOC}/redis-server.conf /tmp/redis-server.conf
	echo "requirepass \""$PASSWD"\"" >> /tmp/redis-server.conf
	echo "masterauth \""$PASSWD"\"" >> /tmp/redis-server.conf
	echo "replica-announce-ip \"$LHOST\"" >> /tmp/redis-server.conf
	echo /tmp/redis-server.conf
	cp /tmp/redis-server.conf /etc/redis/redis-server.conf
	chown redis:redis /etc/redis/redis-server.conf
	chmod 640 /etc/redis/redis-server.conf
}

generate_redis_service()
{
cp ${TEMPLATE_LOC}/redis-server.service /tmp/redis-server.service
echo /tmp/redis-server.service
cp /tmp/redis-server.service /etc/systemd/system/redis-server.service
chmod 644 /etc/systemd/system/redis-server.service
chown root:root /etc/systemd/system/redis-server.service
}

generate_sentinel_service()
{
cp ${TEMPLATE_LOC}/redis-sentinel.service /tmp/redis-sentinel.service
cp /tmp/redis-sentinel.service  /etc/systemd/system/redis-sentinel.service
chmod 644 /etc/systemd/system/redis-sentinel.service
chown root:root /etc/systemd/system/redis-sentinel.service
echo /tmp/redis-sentinel.service
}

generate_sentinel_conf()
{
cp ${TEMPLATE_LOC}/redis-sentinel.conf /tmp/redis-sentinel.conf
sed -i -e "s/MHOST/$MHOST/g" /tmp/redis-sentinel.conf
sed -i -e "s/LHOST/$LHOST/g" /tmp/redis-sentinel.conf
sed -i -e "s/PASSWD/$PASSWD/g" /tmp/redis-sentinel.conf
sed -i -e "s/MASTER/$MASTER/g" /tmp/redis-sentinel.conf
echo /tmp/redis-sentinel.conf
cp /tmp/redis-sentinel.conf /etc/redis/redis-sentinel.conf
chown redis:redis /etc/redis/redis-sentinel.conf
chmod 640 /etc/redis/redis-sentinel.conf
}

create_acl_file()
{
$REDIS_CLI -p  6379 -a $PASSWD acl list > /etc/redis/users.acl

}
cluster_clean_up()
{
##stopiing systemd services
systemctl stop redis-redis
systemctl stop redis-sentinel
systemctl disable redis-server
systemctl disable redis-sentinel
##cleaning up fiiles
rm /etc/redis/redis-sentinel.conf
rm /etc/redis/redis-server.conf
rm -rf /var/lib/redis/db/*
}
### Main block

if [ -f  /etc/redis/redis-server.conf ] || [ -f  /etc/redis/redis-sentinel.conf ]
   then
      echo "Port in use, can't continue. Please choose different port"
   else
      generate_redis_conf
      generate_redis_service
      generate_sentinel_service
      generate_sentinel_conf
      if [ "$MHOST" !=  "$LHOST" ];
      then
        echo replicaof $MHOST $PORT >> /etc/redis/redis-server.conf
      else
        echo  "Node is Master.So, not adding replicaof parameter"
      fi
      systemctl daemon-reload
      systemctl enable redis-server
      systemctl enable redis-sentinel
      systemctl start redis-server
      systemctl start redis-sentinel
      systemctl status redis-server
      systemctl status redis-sentinel
   fi
