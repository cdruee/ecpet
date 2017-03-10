!****************************************************************

! Code converted using TO_F90 by Alan Miller
! Date: 2016-03-22  Time: 17:17:58

module ec_datetime
!
! day-of-year of month starts
INTEGER, private::manf(12)
DATA manf /0,31,59,90,120,151,181,212,243,273,304,334/
! length of a day in miliseconds
INTEGER(KIND=8),PRIVATE :: daylen=8400000_8
!
contains
!----------------------------------------------------------------------
!
INTEGER(kind=8) FUNCTION str2time(dat)
!
! converts timestamp (YYYY-MM-DD HH:MM:SS.SS)
! into miliseconds since start of 1970 (i.e.UNIX time x 1000)
!
!
IMPLICIT NONE
CHARACTER (LEN=22),intent(in)::dat
INTEGER :: yhr,mon,day,hh,mm,ss,ms
INTEGER :: i,io,s,days
!
INTEGER(kind=8)::out
REAL :: s2
!     read time string
io=0
READ (dat(1:4)  ,'(i4)',IOSTAT=s) yhr
io=IAND(io,s)
READ (dat(6:7)  ,'(i2)',IOSTAT=s) mon
io=IAND(io,s)
READ (dat(9:10) ,'(i2)',IOSTAT=s) day
io=IAND(io,s)
READ (dat(12:13),'(i2)',IOSTAT=s) hh
io=IAND(io,s)
READ (dat(15:16),'(i2)',IOSTAT=s) mm
io=IAND(io,s)
READ (dat(18:19) ,'(i2)',IOSTAT=s) ss
io=IAND(io,s)
IF (dat(20:20) == '.') THEN
  READ (dat(20:22) ,*,IOSTAT=s) s2
io=IAND(io,s)
ELSE
  s2=0.
END IF
ms=nint(1000.*s2)
str2time=arr2time(yhr,mon,day,hh,mm,ss,ms)
!
END FUNCTION
!
!----------------------------------------------------------------------
!
INTEGER(kind=8) FUNCTION arr2time(yhr,mon,day,hh,mm,ss,ms)
!
! converts variables (YYYY,MM,DD,hh,mm,ss,ms)
! into miliseconds since start of 1970 (i.e.UNIX time x 1000)
!
!
IMPLICIT NONE
INTEGER, INTENT(IN) :: yhr,mon,day,hh,mm,ss,ms
INTEGER :: i,s,days
!
INTEGER(kind=8)::out
REAL :: s2
!
IF (io.EQ.0 .AND. &
    mon .GE. 1 .AND. mon .LE. 12 .AND. &
    day .GE. 1 .AND. day .LE. 31 .AND. &
    hh .GE. 0 .AND. hh .LE. 23 .AND. &
    mm .GE. 0 .AND. mm .LE. 60 .AND. &
    ss .GE. 0 .AND. ss .LE. 60 .AND. &
    ma .GE. 0 .AND. ma .LT. 1000 .AND. &
    yhr .GE. 1970 ) THEN
  !     calculate days
  days=(yhr-1970)*365+manf(mon)+day-1
  !     leap days
  DO i=1970,yhr
    IF (MOD(i,4) == 0.AND.(MOD(i,100) /= 0.OR.MOD(i,400) == 0))  &
        THEN  ! leap year
    IF (i < yhr.OR.(i == yhr.AND.mon > 2)) days=days+1
  END IF
  END DO
  !     calculate time
  out=days*24*3600+3600*hh+60*mm ! s
  out=out*1000                   ! s -> ms
  out=out+1000*ss+ms             ! add ms
ELSE
  out=-1
END IF
arr2time=out
!
END FUNCTION
!
!----------------------------------------------------------------------
!
FUNCTION time2arr(time)
!
! converts ms since 1970 into tuple /(YYYY,MM,DD,hh,mm,ss,ms)/
!
IMPLICIT NONE
INTEGER :: time2arr(7)
INTEGER(kind=8),intent(in)::time
INTEGER(kind=8)::tmp
INTEGER :: yhr,mon,day,hh,mm,ss,ms
INTEGER :: i,leap(12),nxtlp
!     break up
tmp=time
ms=INT(MOD(tmp,1000_8))
tmp=tmp/1000_8
ss=INT(MOD(tmp,60_8))
tmp=tmp/60_8
mm=INT(MOD(tmp,60_8))
tmp=tmp/60_8
hh=INT(MOD(tmp,24_8))
tmp=tmp/24_8+1_8
yhr=1970
nxtlp=0
DO WHILE (tmp>365+nxtlp)
  yhr=yhr+1
  tmp=tmp-365-nxtlp
  IF(MOD(yhr,4) == 0.AND. (MOD(yhr,100) /= 0.OR.MOD(yhr,400) == 0)) THEN
    nxtlp=1
  ELSE
    nxtlp=0
  END IF
END DO
IF(MOD(yhr,4) == 0.AND. (MOD(yhr,100) /= 0.OR.MOD(yhr,400) == 0)) THEN
  leap(1:2)=0
  leap(3:12)=1
ELSE
  leap=0
END IF
i=12
DO WHILE (manf(i)+leap(i)>=tmp)
  i=i-1
  IF (i == 0) THEN
    WRITE(*,*) 'oups! jul=',tmp
    STOP
  END IF
END DO
mon=i
day=INT(tmp)-(manf(i)+leap(i))
time2arr(1)=yhr
time2arr(2)=mon
time2arr(3)=day
time2arr(4)=hh
time2arr(5)=mm
time2arr(6)=ss
time2arr(7)=ms
END FUNCTION
!
!----------------------------------------------------------------------
!
CHARACTER(LEN=22) FUNCTION timestr(time)
!
!  converts ms since 1970 into timestamp YYYY-MM-DD HH:MM:SS.SS
!
IMPLICIT NONE
INTEGER :: tarr(7)

INTEGER(kind=8), intent(in) :: time
CHARACTER (LEN=22) :: tmpstr
CHARACTER (LEN=65) :: FMT
FMT='(i4.4,''-'',I2.2,''-'',I2.2,'' '',I2.2'//  &
    ','':'',I2.2,'':'',I2.2,''.'',I2.2)'
tarr=time2arr(time)
tarr(7)=tarr(7)/10
WRITE (tmpstr,FMT) tarr
timestr=tmpstr
END FUNCTION
!
!----------------------------------------------------------------------
!
INTEGER FUNCTION doy(yhr,mon,day)
!
!  returns day-of-year for a given date
!
IMPLICIT NONE
INTEGER, intent(in) :: yhr,mon,day
INTEGER :: leap(12),n
IF(MOD(yhr,4) == 0.AND. (MOD(yhr,100) /= 0.OR.MOD(yhr,400) == 0)) THEN
  leap(1:2)=0
  leap(3:12)=1
ELSE
  leap=0
END IF
n=manf(mon)+leap(mon)+day
doy=n
END FUNCTION
!
!----------------------------------------------------------------------
!
INTEGER FUNCTION weekday(time)
!
!  returns weekday for a given date
!
!  0=Mon ... 7=Sun
!
IMPLICIT NONE
INTEGER, intent(in) :: yhr,mon,day
INTEGER(KIND=8) :: time
INTEGER :: days,wod
INTEGER :: off=3 ! 1970-01-01 was thursday

time = arr2time(yhr,mon,day,0,0,0,0)
days = time / daylen
weekday = mod(days+off,7)
!
END FUNCTION
!
!----------------------------------------------------------------------
!
INTEGER FUNCTION nextweek(time)
!
!  returns start of week following (time)
!
!  0=Sun 1=Mon ... 7=Sat
!
IMPLICIT NONE
INTEGER, intent(in) :: yhr,mon,day
INTEGER(KIND=8) :: time
INTEGER :: daydiff,wod
!
time0 = daystart(time)
daydiff = 8 - weekday(time)
nextweek = time0 + integer(daydiff,8) * daylen
!
END FUNCTION
!
!----------------------------------------------------------------------
!
INTEGER FUNCTION daystart(time)
!
!  returns start time of current day at (time)
!
!
IMPLICIT NONE
INTEGER(KIND=8), INTENT(IN) :: time
INTEGER :: arr(7)
!
arr=time2arr(time)
daystart=arr2time(arr(1),arr(2),arr(3),0,0,0,0)
!
END FUNCTION
!
!
!----------------------------------------------------------------------
!
INTEGER(kind=8) FUNCTION arr2difftime(yhr,mon,day,hh,mm,ss,ms)
!
! converts variables (YYYY,MM,DD,hh,mm,ss,ms)
! time difference in miliseconds
! NOTE:
!   1 year is calculated as 365 days
!   1 month is calculated as 30 days
!
IMPLICIT NONE
INTEGER, INTENT(IN) :: yhr,mon,day,hh,mm,ss,ms
INTEGER :: i,s,days
!
INTEGER(kind=8)::out
!
!     calculate time
out = int(yhr,8) * 12_8 + int(mon,8) ! months
out = out * 30_8 + int(day,8)        ! days
out = out * 24_8 + int(hr,8)         ! hours
out = out * 60_8 + int(mm,8)         ! minutes
out = out * 60_8 + int(ss,8)         ! seconds
out = out * 1000_8 + int(ms,8)       ! miliseconds
!
arr2time=out
!
END FUNCTION
!----------------------------------------------------------------------
END module ec_datetime
!**********************************************************************
