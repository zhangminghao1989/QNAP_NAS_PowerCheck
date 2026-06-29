# 威联通NAS设置Ping不通路由器自动关机

仅在威联通 QTS-416上测试通过，其他机型需自行修改适配。 原理是使用NAS跑脚本ping路由器或者某个没断电可以正常网络联通的设备，如果断电，这个设备必然ping不通，超过一定次数，可判定为断电，调用脚本关机。

由于每次升级固件后Crontab都会被重置，改为开机运行脚本，脚本内循环调用，升级固件不会影响脚本运行。

-h 可以查看帮助

-d 演习模式，不会实际执行关机指令，可以测试下脚本是否跑通

-c 会根据配置参数计算出是否有足够实际来做ping检测和关机操作，具体为：

检测可用时间 = ups断电支持时间 - NAS关机时间 - 机动时间 - 运行周期时间间隔

检测时间 = 检测间隔 * 一次ping时间

如果检测可用时间<检测时间，会提示，此时需要调整参数，保证NAS有足够时间关机

# 需要配置的参数
**是否输出qnap日志，默认开**

log=true

**断电后，UPS预估可用时间，单位分钟**

live_min=10

**NAS关机预估耗时，单位分钟**

shutdown_min=5

**预留机动时间，单位分钟**

buffer_min=3

**ping检查失败最大次数**

check_cnt=5

**ping检查间隔**

interval_sec=3

**ping的IP，一般为路由器**

ip=192.168.50.1

**脚本调用间隔，单位秒**

task_interval_sec=60

**脚本运行前等待时间，单位分钟，避免未完全启动就开始运行脚本，造成直接关机**

wait_time=30m

# 添加脚本到启动时运行autorun.sh

配置方式详细可以参考https://www.qnap.com.cn/zh-cn/how-to/faq/article/running-your-own-application-at-startup

首先将脚本下载到本地并配置可执行权限

加载autorun.sh所在的分区

`/etc/init.d/init_disk.sh mount_flash_config`

打开autorun.sh文件

`sudo vi /tmp/nasconfig_tmp/autorun.sh`

将脚本运行命令添加到autorun.sh文件中

`/share/homes/admin/powerchk.sh > /dev/null 2>&1 &`

卸载autorun.sh所在的分区

`/etc/init.d/init_disk.sh umount_flash_config`

最后在管理页面启用autorun.sh
