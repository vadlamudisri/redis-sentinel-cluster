#
##########################################################################################
#!/bin/bash
REDIS_CLI=/opt/redis-stack/bin/redis-cli
ENV=`/bin/cat /etc/igenvironment`
RED_ID=`/bin/pgrep redis-server`
SENT_ID=`/bin/pgrep redis-sentinel`
HOSTSTR=`/bin/hostname -s|cut -c1-5`
if   [ -z "$RED_ID" ] || [ -z "$SENT_ID"  ]
 then
        /bin/echo "redis or sentinel is down on `hostname`.Please check cluster status running  /usr/local/bin/redis-info"
 else
        PASSWD=`/bin/grep masterauth /etc/redis/redis-server.conf|awk '{print $2}'|tr -d "\""`
     if [ -n  "$PASSWD"  ]
        then
                MASTER_HOST=`$REDIS_CLI -p 26379  sentinel masters|/bin/grep $HOSTSTR`
                MASTER_NAME=`$REDIS_CLI -p 26379  sentinel masters|/bin/grep  $ENV-master`
                $REDIS_CLI -p 6379 -h ${MASTER_HOST} -a ${PASSWD} info replication 2>/dev/null |/bin/grep -i slave|/bin/grep ${HOSTSTR}|/bin/awk -F "=" '{print $2}'|/bin/awk -F "," '{print $1}' > /tmp/slaves
                KEYS_COUNT=`$REDIS_CLI -p 6379 -h ${MASTER_HOST} -a ${PASSWD} dbsize 2>/dev/null`
                /bin/echo "KeyCount Before Flush - $KEYS_COUNT"

                $REDIS_CLI -p 6379 -h ${MASTER_HOST} -a ${PASSWD} flushall 2>/dev/null
                KeysCount_postflush=`$REDIS_CLI -p 6379 -h ${MASTER_HOST} -a ${PASSWD} dbsize 2>/dev/null`
                /bin/echo KeyCount After Flush - $KeysCount_postflush

                if  [  "$KeysCount_postflush"  ==  0 ]
                        then
                                /bin/echo "Cache Clean Successful"
                                /bin/echo "`date` - Redis master - ${MASTER_NAME} cache clean up completed succesfully " >> /tmp/redis_cache_clean.log
                                /bin/echo slave keys counts
                                for slave in `/bin/cat /tmp/slaves`
                                        do
                                                /bin/echo $slave :
                                                $REDIS_CLI -p 6379 -h ${slave} -a ${PASSWD} dbsize 2>/dev/null
                                        done
                else
                        /bin/echo "Cache Clean did not Complete"
                        /bin/echo "`date` - Redis master - ${MASTER_NAME} cache clean up failed " >> /tmp/redis_cache_clean.log
                fi
        else
                /bin/echo "Password is null, can't continue"
        fi
fi
