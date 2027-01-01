# Traditional Chinese from the simplified list: Windows' own character mapping, then the words Taiwan uses.
# Run it after a change to cn.txt (Windows only): python Source/text/traditional.py
import ctypes,re,os
os.chdir(os.path.dirname(os.path.abspath(__file__)))
s=open('languages/cn.txt',encoding='utf-8').read()
W={'鼠标':'滑鼠','屏幕':'螢幕','文件夹':'資料夾','暂离':'暫離','地精':'哥布林','暗夜精灵':'夜精靈','艾泽里特':'艾澤萊','邪能':'魔化','保存':'儲存','优秀':'優良','稀有':'精良','只蜗牛':'隻蝸牛','复制':'複製','重复':'重複','恢复':'恢復','布置':'佈置','计入':'列入計算','面板':'面板','日志':'日誌','矮人':'矮人','后':'後','里面':'裡面','里':'裡','只能':'只能'}
for a in sorted(W,key=len,reverse=True): s=s.replace(a,W[a])
f=ctypes.windll.kernel32.LCMapStringEx
n=f('zh-CN',0x04000000,s,len(s),None,0,None,None,0);b=ctypes.create_unicode_buffer(n);f('zh-CN',0x04000000,s,len(s),b,n,None,None,0);s=b[:n]
for a,b in {'怎么':'怎麼','干凈':'乾淨','凈':'淨','并在線':'並上線','戰斗':'戰鬥','圖鑒':'圖鑑','喂':'餵','適用于':'適用於','其余':'其餘','游戲':'遊戲','窗口':'視窗','列入計算':'計入','什么':'什麼','性格':'個性','它們的尾巴':'牠們的尾巴','刮沙':'颳沙','徑直':'直接','“':'「','”':'」','搜索':'搜尋','日歷':'日曆','裡程碑':'里程碑','一周':'一週','每周':'每週','并':'並','只用于':'只用於','空閑':'空閒','示例':'範例','視圖':'檢視','載入':'載入','解鎖':'解鎖','占':'佔','獎杯':'獎盃','當前版本':'目前版本','玩家的漁獲記錄':'玩家的漁獲紀錄',
  '非常精良':'非常稀有','公裡':'公里','表跟不上':'錶跟不上','兩塊表':'兩塊錶','大家伙':'大傢伙','松動':'鬆動','脈沖':'脈衝','變干':'變乾','胡蘿卜':'胡蘿蔔','制作':'製作','腌制':'醃製','觸須':'觸鬚','三周':'三週','于':'於'}.items(): s=s.replace(a,b)
s=re.sub('(?<![唯])([一兩二三四五六七八九十幾每這那整\\d])只(?=[^能有在會要用是])',r'\1隻',s) # the word for one animal or one thing
open('languages/tw.txt','w',encoding='utf-8',newline='\n').write(s)
