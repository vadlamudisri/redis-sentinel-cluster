#!/bin/bash

# Configuration
event_type=$1
event_data=$2
EMAIL_TO="srinivas.vadlamudi@ig.com"
EMAIL_SUBJECT="Redis Sentinel Notification"
EMAIL_FROM="DBA Support"

# Function to send email notification
send_email() {
    local subject=$1
    local body=$2

    echo -e "Subject:${subject}\nFrom:${EMAIL_FROM}\nTo:${EMAIL_TO}\n\n${body}" | sendmail -t
}


    case ${event_type} in
        "+switch-master")
            #log_event "Master switch detected: ${event_data}"
            #send_email "Master switch detected" "A master switch event occurred: ${event_data}"
            #echo "A master switch event occurred: ${event_data}" |mailx -s  "Master switch detected on `hostname`" ${EMAIL_TO}
            echo "A master switch event occurred: ${event_data}" | mailx -s  "`echo ${event_data}|awk '{print $1}'` Master switch detected on `hostname`" ${EMAIL_TO}
            ;;
        "+failover-end")
            #log_event "Failover completed: ${event_data}"
            #send_email "Failover completed" "A failover event was completed: ${event_data}"
            echo "A failover event was completed: ${event_data}" |mailx -s  "Failover Completed event detected on `hostname`" ${EMAIL_TO}
            ;;
        *)
            echo log_event "Unhandled event: ${event_type} ${event_data}"
            ;;
    esac
