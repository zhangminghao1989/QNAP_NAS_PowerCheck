#!/bin/bash
# @since 2026/06/29
# @description ping the router,if power shutdown,router will shutdown,ping will fail,if ping fail>N,shutdown NAS
# Using "init" script to mount the flash.
# /etc/init.d/init_disk.sh mount_flash_config
# sudo vi /tmp/nasconfig_tmp/autorun.sh
# Add the following content to the autorun.sh file.
# /share/homes/admin/powerchk.sh > /dev/null 2>&1 &
# Umount the flash.
# /etc/init.d/init_disk.sh umount_flash_config
# The QNAP GUI has the ability to view the autorun.sh content. Allow running autorun.sh during startup.

function usage()
{
echo "$ARG0 usage:
    $ARG0 -c check parameter
    $ARG0 -h help
    $ARG0 -d drill,not really shutdown
    "
}
# write qnap log
log=true
# UPS live minute
live_min=10
# nas shutdown cost minute
shutdown_min=5
# buffer minute
buffer_min=3
# ping check count
check_cnt=5
# ping check interval seconds
interval_sec=3
# ping ip,default can set router
ip=192.168.50.1
# script call iterval
task_interval_sec=60
# Waiting for start time
wait_time=30m
# shutdown cost second= shutdown cost + buffer time
shutdown_buffer_cost_min=`expr $shutdown_min + $buffer_min`
#echo "shutdown_buffer_cost_min = $shutdown_buffer_cost_min"
shutdown_buffer_cost_sec=`expr $shutdown_buffer_cost_min \* 60`
#echo "shutdown_buffer_cost_sec = $shutdown_buffer_cost_sec"
# check cost = check interval * check_count
check_cost_max_sec=`expr $interval_sec \* $check_cnt`
#echo "check_cost_max_sec = $check_cost_max_sec"

# check can use seconds = live_min - shutdown_cost - one_crontab_interval
check_can_use_sec=`expr $live_min \* 60 - $shutdown_buffer_cost_sec - $check_cost_max_sec - $task_interval_sec`
#echo "check_can_use_sec = $check_can_use_sec"
DRILL=false
while getopts "dhc" opts
do
    case $opts in
    c)
        echo "shutdown cost(s)      = $shutdown_buffer_cost_sec s"
        echo "ping check cost(s)    = $check_cost_max_sec s"
        echo "ping check can use(s) = $check_can_use_sec s"
        if [ $check_cost_max_sec -gt $check_can_use_sec ]; then
            echo "alert:ping check cost time < ping can use time !!! may got not enought time to shutdown"
        else
            echo "parameter all OK!!!"
        fi
        exit;
    ;;
    h)
    usage; exit;
    ;;
    d)
        DRILL=true
    esac
done

# ping fail counter
if [ $DRILL = false ]; then
    log_tool -t 0 -N "Power Check" -G "NAS Power Status" -a "[Power Check] Power check will start in $wait_time minutes." 4
    sleep $wait_time
fi
while true
do
    fail_cnt=0
    while [ $fail_cnt -le $check_cnt ]; do
        now=`date "+%Y-%m-%d %H:%M:%S"`
        if ping -c 1 $ip > /dev/null; then
            echo "$now $ip ping success"
            if [ $log = true ]; then
                log_tool -t 0 -N "Power Check" -G "NAS Power Status" -a "[Power Check] ping success" 4
            fi
            break
        else
            let fail_cnt++
            echo "$ip ping fail,count $fail_cnt"
            log_tool -t 0 -N "Power Check" -G "NAS Power Status" -a "[Power Check] $ip ping fail,fail count $fail_cnt" 4
            if [ $fail_cnt -ge $check_cnt ]; then
                echo "$now $ip ping fail,fail count $fail_cnt great than $check_cnt,start to shutdown NAS"
                if [ $log = true ]; then
                    log_tool -t 1 -N "Power Check" -G "NAS Power Status" -a "[Power Check] ping fail count great than $check_cnt, shut down NAS" 2
                fi
                if [ $DRILL = true ]; then
                    echo "drill end ,$ip check fail"
                    exit;
                else
                    /sbin/poweroff
                fi
                break
            fi
            sleep $interval_sec
        fi
    done
    if [ $DRILL = true ]; then
        exit;
    else
        sleep $task_interval_sec
    fi
done
