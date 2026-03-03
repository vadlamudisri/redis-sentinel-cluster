###################################################################################################
#    Script - create_redis_user_acl.sh
#    Desc - To create redis user if an app team wants to use their existing cluster for another app.
#    Author - Srinivas Vadlamudi Dt.20-10-2025 Ver - 1.0
#
###################################################################################################
#!/bin/bash

REDIS_CLI=/opt/redis-stack/bin/redis-cli
ENV=`/bin/cat /etc/igenvironment`
RED_ID=`/bin/pgrep redis-server`
SENT_ID=`/bin/pgrep redis-sentinel`
HOSTSTR=`/bin/hostname -s|cut -c1-5`
APP_PASSWD=$(date +%s | sha256sum | base64 | head -c 20)

if [[ $# != 1 ]] ; then
    tput bold
    echo "Usage: create_redis_user_acl.sh -app=" >&2
    echo "Usage: -app - app name " >&2
    echo "Usage: In redis username name is case sensitive " >&2
    echo "Usage: Redis user created will be of format  <app>-<env>-user" >&2
    exit 1
fi


for param in $*
do
    case ${param} in
      -app=*|APP=*|App=)              ### Replicaset Name to check
         APP=`echo ${param} | cut -f2 -d\=`
         #echo ${RS}
         shift 1
         ;;
      *)
         echo "Invalid input"
         shift 1
         ;;
    esac
done

echo "User - ${APP}-${ENV}-user" > /tmp/passwd.txt
echo "Pass - $APP_PASSWD" >> /tmp/passwd.txt

if   [ -z "$RED_ID" ] || [ -z "$SENT_ID"  ]
 then
        /bin/echo "redis or sentinel is down on `hostname`.Please check cluster status running  /usr/local/bin/redis-info"
 else
        PASSWD=`/bin/grep masterauth /etc/redis/redis-server.conf|awk '{print $2}'|tr -d "\""`
        MASTER_HOST=`$REDIS_CLI -p 26379  sentinel masters|/bin/grep $HOSTSTR`
        MASTER_NAME=`$REDIS_CLI -p 26379  sentinel masters|/bin/grep  $ENV-master`
        $REDIS_CLI -p 6379 -h ${MASTER_HOST} -a ${PASSWD} info replication 2>/dev/null |/bin/grep -i slave|/bin/grep ${HOSTSTR}|/bin/awk -F "=" '{print $2}'|/bin/awk -F "," '{print $1}' > /tmp/slaves

     if [ -n  "$PASSWD"  ] &&  [ -n "$APP" ]
        then
                echo "ACL LOAD" > /tmp/acl
                echo "ACL SETUSER ${APP}-${ENV}-user ~* &*  on >${APP_PASSWD}  +@all  -@admin  +info +client|list +slowlog|get" >> /tmp/acl
                echo "ACL SAVE" >> /tmp/acl
                echo "ACL LOAD" >> /tmp/acl
                echo " Creating ACL on master - $MASTER_HOST"
                $REDIS_CLI -p  6379 -h ${MASTER_HOST} -a $PASSWD acl list 2>/dev/null > /tmp/acl.log
                /bin/grep ${APP}-${ENV}-user /tmp/acl.log
                if  [ $? = 0 ]
                then
                        echo "User Exists"
                else
                $REDIS_CLI -p 6379 -h ${MASTER_HOST} -a ${PASSWD} < /tmp/acl 2>/dev/null
                $REDIS_CLI -p  6379 -h ${MASTER_HOST} -a $PASSWD acl list 2>/dev/null
                fi
                for slave in `cat /tmp/slaves`
                do
                        /bin/echo "Creating ACL on slave - $slave"
                        $REDIS_CLI -p  6379 -h ${slave} -a $PASSWD acl list  2>/dev/null > /tmp/acl.log
                        /bin/grep ${APP}-${ENV}-user /tmp/acl.log
                if  [ $? = 0 ]
                then
                        echo "User Exists"
                else

                        $REDIS_CLI -p 6379 -h ${slave} -a ${PASSWD} < /tmp/acl 2>/dev/null
                        $REDIS_CLI -p  6379 -h ${slave} -a $PASSWD acl list 2>/dev/null
                fi
                done
                /bin/echo "User Details in /tmp/passwd.txt"
                else
                        /bin/echo "App Name required"
                fi
fi
