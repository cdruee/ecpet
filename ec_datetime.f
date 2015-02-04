c****************************************************************
      module ec_datetime
      integer,private::manf(12)
      data manf /0,31,59,90,120,151,181,212,243,273,304,334/
      contains
c----------------------------------------------------------------------
      integer(kind=8) function str2time(dat)
      implicit none
c     calculates ms since 1970
      character(len=22),intent(in)::dat
      integer:: yhr,mon,day,hh,mm,ss,ms
      integer:: i,days
      integer(kind=8)::out
      real:: s2
c     read time string
      read (dat(1:4)  ,'(i4)') yhr
      read (dat(6:7)  ,'(i2)') mon
      read (dat(9:10) ,'(i2)') day
      read (dat(12:13),'(i2)') hh
      read (dat(15:16),'(i2)') mm
      read (dat(18:19) ,'(i2)') ss
      if (dat(20:20).eq.'.') then
        read (dat(20:22) ,*) s2
      else
        s2=0.
      endif
      ms=nint(1000.*s2)
c     calculate days
      days=(yhr-1970)*365+manf(mon)+day-1
c     leap days
      do i=1970,yhr
        if (mod(i,4).eq.0.and.(mod(i,100).ne.0.or.mod(i,400).eq.0))
     &    then  ! leap year
          if (i.lt.yhr.or.(i.eq.yhr.and.mon.gt.2)) days=days+1
        endif
      enddo
c     calculate time
      out=days*24*3600+3600*hh+60*mm ! s
      out=out*1000                   ! s -> ms
      out=out+1000*ss+ms             ! add ms
      str2time=out
      end function
c----------------------------------------------------------------------
      function time2arr(time)
      implicit none
c     calculates ms since 1970
      integer::time2arr(7)
      integer(kind=8),intent(in)::time
      integer(kind=8)::tmp
      integer:: yhr,mon,day,hh,mm,ss,ms
      integer:: i,leap(12),nxtlp
c     break up
      tmp=time
      ms=int(mod(tmp,1000_8))
      tmp=tmp/1000_8
      ss=int(mod(tmp,60_8))
      tmp=tmp/60_8
      mm=int(mod(tmp,60_8))
      tmp=tmp/60_8
      hh=int(mod(tmp,24_8))
      tmp=tmp/24_8+1_8
      yhr=1970
      nxtlp=0
      do while (tmp>365+nxtlp)
        yhr=yhr+1
        tmp=tmp-365-nxtlp
        if(mod(yhr,4).eq.0.and.
     &     (mod(yhr,100).ne.0.or.mod(yhr,400).eq.0)) then
          nxtlp=1
        else
          nxtlp=0
        endif
      enddo
      if(mod(yhr,4).eq.0.and.
     &     (mod(yhr,100).ne.0.or.mod(yhr,400).eq.0)) then
        leap(1:2)=0
        leap(3:12)=1
      else
        leap=0
      endif
      i=12
      do while (manf(i)+leap(i)>=tmp)
        i=i-1
        if (i.eq.0) then
          write(*,*) 'oups! jul=',tmp
          stop
        endif
      enddo
      mon=i
      day=int(tmp)-(manf(i)+leap(i))
      time2arr(1)=yhr
      time2arr(2)=mon
      time2arr(3)=day
      time2arr(4)=hh
      time2arr(5)=mm
      time2arr(6)=ss
      time2arr(7)=ms
      end function
c----------------------------------------------------------------------
      character(len=22) function timestr(time)
      implicit none
      integer :: tarr(7)
      integer(kind=8), intent(in) :: time
      character(len=22) :: tmpstr
      character(len=65) :: fmt
      fmt='(i4.4,''-'',i2.2,''-'',i2.2,'' '',i2.2'//
     &      ','':'',i2.2,'':'',i2.2,''.'',i2.2)'
      tarr=time2arr(time)
      tarr(7)=tarr(7)/10
      write (tmpstr,fmt) tarr
      timestr=tmpstr
      end function
c----------------------------------------------------------------------
      integer function doy(yhr,mon,day)
      implicit none
      integer,intent(in) :: yhr,mon,day
      integer leap(12),n
      if(mod(yhr,4).eq.0.and.
     &     (mod(yhr,100).ne.0.or.mod(yhr,400).eq.0)) then
        leap(1:2)=0
        leap(3:12)=1
      else
        leap=0
      endif
      n=manf(mon)+leap(mon)+day
      doy=n
      end function
c----------------------------------------------------------------------
      end module ec_datetime
c**********************************************************************
