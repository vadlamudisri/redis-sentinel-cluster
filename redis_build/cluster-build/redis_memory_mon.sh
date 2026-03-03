########################################################################################
#
#    Script: redis_memory_mon.sh
#    Description: To restart redis-server service on slave in case of high memory usage
#    Author: Srinivas Vadlamudi
#    Version: 1.0 dt 09-12-2024
#
##########################################################################################
#!/bin/bash
REDIS_CLI=/opt/redis-stack/bin/redis-cli
ENV=`/bin/cat /etc/igenvironment`
RED_ID=`/bin/pgrep redis-server`
SENT_ID=`/bin/pgrep redis-sentinel`
HOSTSTR=`/bin/hostname -s|cut -c1-5`
HOST=`/bin/hostname`
HOST_MEM=`/bin/free -h|grep Mem|awk '{print $2}'|tr -d "Gi"`
R_MEM=`/bin/ps -A -O rss|grep redis-server|grep -v grep|awk '{print $2}'`
RED_MEM=$((R_MEM/1024/1024))
MAX_MEM=`/bin/grep maxmemory /etc/redis/redis-server.conf|/bin/tail -1|/bin/awk '{print $2'}|/bin/tr -d "gb"`
MEM_LIMIT=$((MAX_MEM+MAX_MEM/4))

if   [ -z "$RED_ID" ] || [ -z "$SENT_ID"  ]
 then
        /bin/echo "redis or sentinel is down on `hostname`.Please check cluster status running  /usr/local/bin/redis-info"
 else
        PASSWD=`/bin/grep masterauth /etc/redis/redis-server.conf|awk '{print $2}'|tr -d "\""`
     if [ -n  "$PASSWD"  ]
        then
                MASTER_HOST=`$REDIS_CLI -p 26379  sentinel masters|/bin/grep $HOSTSTR`
                MASTER_NAME=`$REDIS_CLI -p 26379  sentinel masters|/bin/grep  $ENV-master`

                if  [  "$MASTER_HOST"  ==  "$HOST" ]
                        then
                                /bin/echo "`date` :This is a master host. You have to investigate high memory usage" >> /tmp/redis_service_restart.log
                else
                        if  [ "$RED_MEM" -ge "$MEM_LIMIT" ]
                          then
                            /bin/echo $HOST_MEM
                            /bin/echo $RED_MEM
                            /bin/echo $MAX_MEM

                            /bin/echo "`date` :Restarting redis-service" >> /tmp/redis_service_restart.log
                            /bin/systemctl restart redis-server
                          else
                               /bin/echo "`date` :Redis Memory usage normal" >> /tmp/redis_service_restart.log
                        fi
                fi
        else
                /bin/echo "Password is null, can't continue"
        fi
fi
