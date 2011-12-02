c**********************************************************************
      module ec_qcvm
      use ec_nan
c----------------------------------------------------------------------
c     Vickers and Mahrt quality checks
c
c     v01 15.02.2011 derived from turblib v11 
c----------------------------------------------------------------------
      contains

c----------------------------------------------------------------------

      subroutine qcspike (data,mxn,n,l,limit,inc,cons,crit,f,frac,flag)

c----------------------------------------------------------------------
c     removes spikes from data series
c     in/out: DATA series               : real (mxn)
c     in: mxn array dim.                : int
c         Number of data                : int
c         calc stdev over mov L-windows : int
c         LIMIT for spikes (in stdevs)  : real
c         INCrement LIMIT per iteration : real
c         do not remove CONSecutive
c            data classified as spikes  : int
c         CRIT: flage more than .. spks :real
c         Fill (><0) or nan (=0)spikes  : int
c     out:FRACtion of spikes removed    : real
c         FLAG for left spikes          : int
c----------------------------------------------------------------------

      implicit none
      integer cons,mxcons,f
      parameter (mxcons=16)
      real limit,inc,crit
      integer it,i,j,ii,nsum
     &       ,mxn,n,l,il,ir,tl,concnt,nospike
     &       ,removed,flag
     &       ,spike(mxn)
      real data(mxn),tresh,mean,stdv,trfac,frac,vl,vr
      double precision summ,sumq
      logical rm(mxn)

!       print *,'qcspike'
      rm=.false.
      flag=0
c reset flags
      do j=1,mxn
        spike(j)=0
      enddo
c start iteration
      nospike=mxn
      it=1
      do while (it.le.10.and.nospike.gt.0) ! max. 10 Iterations
c        print *,'starting iteration #',it
        nospike = 0
        trfac = (limit+inc*float(it))
        do i=1,n
c          if (mod(i,1000).eq.0) print *,'iteration #',it,' point #',i
c define mowing window-borders
          il = i-l/2
          ir = il+l-1
          if (il.le.1) then
            il = 1
            ir = l
            summ = 0.
            sumq = 0.
            nsum=0
            do j=il,ir
              if (notnan(data(j))) then
                summ = summ + dble(data(j))
                sumq = sumq + dble(data(j)*data(j))
                nsum=nsum+1
              endif
            enddo
          else if (ir.gt.n) then
            il = n-l+1
            ir = n
          else
            if (notnan(data(il))) then
              summ = summ -dble(data(il-1))
              sumq = sumq -dble(data(il-1)*data(il-1))
              nsum=nsum-1
            endif
            if (notnan(data(il))) then
              summ = summ +dble(data(ir))
              sumq = sumq +dble(data(ir)*data(ir))
              nsum=nsum+1
            endif
          endif
c calculate stddev
          if (nsum.gt.2) then
            stdv = sqrt(sngl(sumq-summ*summ/dble(nsum))/float(nsum-1))
            mean = sngl(summ)/float(nsum)
          else
            stdv=nan
            mean=nan
          endif
c flag value
          tresh = trfac*stdv  ! increase thresh. with iteration
          if (notnan(mean).and.notnan(data(i))) then
            if (abs(data(i)-mean).gt.tresh) then
c              print *,'spike detected at',i
              spike(i) = 1
            else 
              spike(i) = 0
            endif
          else
            spike(i) = 0
          endif
        enddo
c count number of consecutive ouliers
        concnt = 0
        do i=1,n
          if (spike(i).gt.0) then
            concnt = concnt+1
            spike((i-concnt+1):i)=concnt
          else
            concnt=0
          endif
        enddo
c loop data to look for oultiers
        i=1
        do while (i.le.n)
          if (spike(i).gt.0) then
c remove short sequences of outliers as spikes
            if(spike(i).lt.cons) then
              il=i-1
              ir=i+spike(i)
              if (il.ge.1) then 
                vl=data(il)
              else
                vl=nan
              endif
              if (ir.le.n) then 
                vr=data(ir)
              else
                vr=nan
              endif
              if (notnan(vl).and.notnan(vr)) then
                do ii=il+1,ir-1
                  if (f.ne.0) then ! interpolate spike
                    data(ii)=vl+(vr-vl)*real(ii-il)/real(ir-il)
                  else            ! set nan spike
                    data(ii)=nan
                  endif
                enddo
                rm(ii)=.true.
              else
                do ii=il+1,ir-1
                  data(ii)=nan
                  rm(ii)=.true.
                enddo
              endif
            else
c mark longer sequences of outliers as no-spike
              spike(i:(i+spike(i)-1))=0
            endif
c advance data position
            i=i+spike(i)
          else
            i=i+1
          endif
        enddo
c count spikes left and removed
        nospike=0
        removed=0
        do i=1,n
          if (spike(i).gt.0) nospike=nospike+1
          if (rm(i)) removed=removed+1
        enddo
        it=it+1
      enddo
      frac=real(removed)/real(n)
!       print *,'iteration #',it,' spikes removed:',removed
      if (removed.gt.int(float(n)*crit)) then
        flag = 1
        print *,'qcspike: numerous spikes :',nint(frac*100.),'%'
      endif
      if (nospike.gt.0) then 
        flag = 2
        print *,'qcspike: WARNING not all spikes removed'
      endif
      end subroutine

c----------------------------------------------------------------------

      subroutine qcampres (data,mxn,n,wid,maxempty,fracempty,flag)

c----------------------------------------------------------------------
c     Qality-check:
c     Resolution of data sufficient for flux calculations
c     Drop outs in data
c     in : DATA series        : real (mxn)
c          MXN array dim.     : int
c          Number of data     : int
c          Window WIDth       : int
c          req MAX EMPTY bins : real
c     out: max FRAC EMPTY bins: real
c          qualtiy FLAG       : int
c----------------------------------------------------------------------

      implicit none
      integer mxn,n,wid
      real data(mxn)
      integer flag
 
      integer nbin,cons
      parameter (nbin=100,cons=50)
      integer i,j,k,bin(nbin),lastbin(cons),ib,empty,maxem
      real range,stdv,mean,rmin,rmax,binwid
      real maxempty,fracempty
      logical ok(mxn)

!       print *,'qcampres'
      flag=0
      maxem = 0
c  create non-nan mask
      where (.not.isnan(data))
        ok=.true.
      elsewhere
        ok=.false.
      endwhere
      if (n.lt.wid) then
        print *,'qcampres: WARNING: not enough data'
        fracempty=1.
        flag=2
        return
      endif
      do i=1,n-wid,wid/2
       if (numnotnan(data(i:(i+wid-1))).gt.2) then
c calculate bin range from mean and stdv and range of data
        stdv = stdv_nan(data(i:(i+wid-1)))
        mean = mean_nan(data(i:(i+wid-1)))
        rmin = minval(data(i:i+wid-1),ok(i:i+wid-1))
        rmax = maxval(data(i:i+wid-1),ok(i:i+wid-1))
        if (rmax-rmin.gt.7.*stdv) then
          rmin = mean - 3.5*stdv
          rmax = mean + 3.5*stdv
        endif
!         print *,mean,stdv,rmin,rmax
        binwid = (rmax-rmin)/float(nbin-1)
c empty the bins
        bin=0
c classify data
        do j=i,i+wid-1
         if (notnan(data(j))) then
          ib = int((data(j)-rmin)/binwid)+1
          if ((ib.le.nbin).and.(ib.ge.1)) bin(ib) = bin(ib) + 1
         endif
        enddo
c count empty bins
        empty = 0
        do j = 1,nbin
          if (bin(j).eq.0) empty = empty +1
        enddo
        maxem = max(maxem,empty)
!         print *,i,empty
!         if (empty.gt.maxempty*nbin) print *,empty,rmin,rmax,mean,stdv
       endif
      enddo
!       if (rflag.eq..false.) print *,'max empty bins:',maxem,'/',nbin
c flag window as too low resolution if too many bins empty
      fracempty=real(maxem)/real(nbin)
!       print *,'fracempty',fracempty
      if (fracempty.gt.maxempty) then
        print *,'qcampres: max empty bins: ',nint(100.*fracempty),'%'
        flag = 2
      endif
      end subroutine

c----------------------------------------------------------------------

      subroutine qcdropout (data,mxn,n,wid,con1,con2,mcon,flag)

c----------------------------------------------------------------------
c     Qality-check:
c     Resolution of data sufficient for flux calculations
c     Drop outs in data
c     in : DATA series        : real (mxn)
c          MXN array dim.     : int
c          Number of data     : int
c          window WIDth       : int
c          max CONSec vals    : int
c     out: Dropouts FLAG      : logical
c----------------------------------------------------------------------

      implicit none
      integer mxn,n
      real data(mxn),rcons
      integer flag
 
      integer wid,nbin,cons
      parameter (nbin=100)
      integer i,j,k,cb(wid),ib,lb,maxcon
      real range,stdv,mean,rmin,rmax,binwid,minbin
      real con1,con2,mcon
      logical fail,ok(mxn)


!       print *,'qcresol'
      flag=0
      maxcon=0
      fail=.false.
c  create non-nan mask
      where (.not.isnan(data))
        ok=.true.
      elsewhere
        ok=.false.
      endwhere
      if (n.lt.wid) then
        print *,'qcdroput: WARNING: not enough data'
        flag=2
        return
      endif
      do i=1,n-wid,wid/2
c  jump over empty intervals
        if (count(ok(i:i+wid-1)).le.2) cycle
c  calculate stddev
        mean = mean_nan(data(i:i+wid-1))
        stdv = stdv_nan(data(i:i+wid-1))
        rmin = minval(data(i:i+wid-1),ok(i:i+wid-1))
        rmax = maxval(data(i:i+wid-1),ok(i:i+wid-1))
        if (rmax-rmin.gt.7.*stdv) then
          rmin = mean - 3.5*stdv
          rmax = mean + 3.5*stdv
        endif
        binwid = (rmax-rmin)/float(nbin-1)
c  caculate bin number and count cb up if bin number is unchanged
        do j=1,wid
          ib = int((data(i+j-1)-rmin)/binwid)+1
          if (j.eq.1) then
            cb(j)=1
          else if (ib.eq.lb) then
            cb(j)=cb(j-1)+1
          else
            cb(j)=1
          endif
          lb=ib
        enddo
c  flag window as too low resolution if too many bins empty
        if (maxval(cb(10:90)).gt.int(con1*real(wid))
     &     .or.maxval(cb(90:100)).gt.int(con2*real(wid))
     &     .or.maxval(cb(1:10)).gt.int(con2*real(wid))) then
          flag=2
          fail=.true.
        endif
        maxcon=max(maxcon,maxval(cb(:)))
        mcon=real(maxcon)/real(wid)
      enddo
      if (fail) print *,'qcdropout: ',maxcon,' consecutive values'
      end subroutine


c----------------------------------------------------------------------

      subroutine qchimom (data,mxn,n,maxskew,minkurt,maxkurt
     &                   ,skew,kurt,flag)

c----------------------------------------------------------------------
c     Quality check:
c     Detect strange higher moments in data
c     in : DATA series        : real (mxn)
c          MXN array dim.     : int
c          Number of data     : int
c          L Haar window width: int
c          Max SKEW           : int(2)
c          Min KURT           : int(2)
c          Max KURT           : int(2)
c     out: SKEWness           : real
c          KURTosis           : real
c          FLAG               : int
c----------------------------------------------------------------------

      implicit none
      integer mxn,n
      real data(mxn),maxskew(2),maxkurt(2),minkurt(2)
      integer flag

      integer i,nv
      double precision sumx,sumy,sumx2,sumxy,d2sum,d3sum,d4sum
      real xq,yq,a,diff,skew,kurt
      logical ok(mxn)

      flag=0
c  create non-nan mask
      where (.not.isnan(data))
        ok=.true.
      elsewhere
        ok=.false.
      endwhere
      if (count(ok).le.5) then
        print *, 'qchimom: WARNING: too many NAN data'
        return
      endif
c  linear regression of non-nan values to eliminate trend
      sumx = 0.
      sumy = 0.
      sumxy = 0.
      sumx2 = 0.
      nv=0
      do i= 1,n
       if (ok(i)) then
        sumx = sumx + dble(i)
        sumy = sumy + dble(data(i))
        sumxy =sumxy+ dble(i)*dble(data(i))
        sumx2 =sumx2+ dble(i)*dble(i)
        nv=nv+1
       endif
      enddo
      xq = sngl(sumx)/float(nv)
      yq = sngl(sumy)/float(nv)
      a  = sngl((sumxy-sumx*sumy/dble(nv))/(sumx2-sumx*sumx/dble(nv)))

c  calculate difference terms of higher moments
      d2sum = 0.
      d3sum = 0.
      d4sum = 0.
      do i= 1,n
       if (ok(i)) then
        diff = data(i)- ( yq + (float(i)-xq)*a)
        d2sum = d2sum+dble(diff*diff)
        d3sum = d3sum+dble(diff*diff*diff)
        d4sum = d4sum+dble(diff*diff*diff*diff)
       endif
      enddo
c      print *,d2sum,d3sum,d4sum

c flag skewness
      skew = (sngl(d3sum)/float(nv))/(sqrt(sngl(d2sum)/float(nv))**3)
      do i=1,2
        if (abs(skew).gt.maxskew(i)) then 
          flag = i
       endif
      enddo

c flag kurtosis
c odrinary definition of kurtosis
c    kurt = (sngl(d4sum)/float(n))/((sngl(d2sum)/float(n))**2) -3.
c vickert/mahrt use this (else 0 would be flagged!)
      kurt = (sngl(d4sum)/float(nv))/((sngl(d2sum)/float(nv))**2)
      do i=1,2
        if (kurt.gt.maxkurt(i).or.kurt.lt.minkurt(i)) then 
          flag = i
        endif
      enddo

      if (flag.gt.1) print *,'qchimom: skew=',skew,', kurt=',kurt
      return
      end subroutine

c----------------------------------------------------------------------

      subroutine qcdisco (data,mxn,n,l,hmax,varmax,flag)

c----------------------------------------------------------------------
c     Quality check:
c     Detect Discontinuities in data (using Haar transformation)
c     in : DATA series        : real (mxn)
c          MXN array dim.     : int
c          Number of data     : int
c          L Haar window width: int
c     out: Haar trans max val : real
c          DiscontinuityFLAG  : int
c----------------------------------------------------------------------
      implicit none
      integer mxn,n,l
      real data(mxn)
      integer flag

      integer i,il,ir,j,ihm,ln,rn
      real mean,stdv,dmin,dmax,scale
      real lm,rm,ht,hmax
      real varl,varr,varrat,varmax
      double precision lx,lx2,rx,rx2
      logical ok(mxn)

!       print *,'qcdisco'
      flag=0
      hmax = 0.
      varmax=0.
c  create non-nan mask
      where (.not.isnan(data))
        ok=.true.
      elsewhere
        ok=.false.
      endwhere
      if (count(ok).le.5) then
        print *, 'qcdisco: WARNING: too many NAN data'
        return
      endif
c calculate mean and stdv and range
      stdv = stdv_nan(data(1:n))
      mean = mean_nan(data(1:n))
      dmin = minval(data(1:n),ok(1:n))
      dmax = maxval(data(1:n),ok(1:n))
c determine scale
      scale = min(stdv,(dmax-dmin)/4.)
c loop data
      do i=l/2,n-l/2
        il = i-l/2+1
        ir = i+l/2
c do quick haar transform with nan removal
        if (i.eq.l/2) then
          rm = 0.
          lm = 0.
          rn=0
          ln=0
          do j=il,i
            if (ok(j)) then
              lm = lm + data(j)
              ln = ln + 1
            endif
          enddo
          do j=i+1,ir
            if (ok(j)) then
              rm = rm + data(j)
              rn = rn + 1
            endif
          enddo
        else
          if (ok(il-1)) then
            lm = lm - data(il-1)
            ln = ln - 1
          endif
          if (ok(i)) then
            lm = lm + data(i)
            ln = ln + 1
            rm = rm - data(i)
            rn = rn - 1
          endif
          if (ok(ir)) then
            rm = rm + data(ir)
            rn = rn + 1
          endif
        endif
c  remember maximum tranform value
        if (min(ln,rn).gt.2) then
          ht = abs(rm/real(rn)-lm/real(ln))/scale
          hmax = max(hmax,abs(ht))
        endif
!         print *,ht
c do quick subwindow variances with nan removal
        if (i.eq.l/2) then
          lx  = 0.
          lx2 = 0.
          rx  = 0.
          rx2 = 0.
          rn=0
          ln=0
          do j=il,i
            if (ok(j)) then
              lx = lx + dble(data(j))
              lx2= lx2+ dble(data(j)*data(j))
              ln= ln+ 1
            endif
          enddo
          do j=i+1,ir
            if (ok(j)) then
              rx = rx + dble(data(j))
              rx2= rx2+ dble(data(j)*data(j))
              rn= rn+ 1
            endif
          enddo
        else
          if (ok(il-1)) then
            lx = lx - dble(data(il-1))
            lx2= lx2- dble(data(il-1)*data(il-1))
            ln = ln - 1
          endif
          if (ok(i)) then
            lx = lx + dble(data(i))
            lx2= lx2+ dble(data(i)*data(i))
            ln = ln + 1
            rx = rx - dble(data(i))
            rx2= rx2- dble(data(i)*data(i))
            rn = rn - 1
          endif
          if (ok(ir)) then
            rx = rx + dble(data(ir))
            rx2= rx2+ dble(data(ir)*data(ir))
            rn = rn + 1
          endif
        endif
        if (ln.gt.2) then
          varl=real(lx2/dble(ln-1)-(lx**2)/(dble(ln)*dble(ln-1)))
        else
          varl=nan
        endif
        if (rn.gt.2) then
          varr=real(rx2/dble(rn-1)-(rx**2)/(dble(rn)*dble(rn-1)))
        else
          varr=nan
        endif
!         print *,ln,rn,lx,lx2,rx,rx2
!      &         ,lx2/dble(ln-1)-(lx**2)/(dble(ln)*dble(ln-1))
!      &         ,rx2/dble(rn-1)-(rx**2)/(dble(rn)*dble(rn-1))
        if (notnan(varl).and.notnan(varr)) then
          varrat=abs(varl-varr)/(stdv**2)
!           print *,mean,varl,varr,(stdv**2),varrat
          varmax=max(varmax,varrat)
        endif
      enddo
c  set flags if needed
      if (hmax.gt.3.) then
        flag = 2
        print *,'qmdisco: Haar max. disontinuity ',hmax,' > 3.'
      else if (hmax.gt.2.) then
        flag = 1
      else
        flag=0
c        print *,'max. Haar value:',hmax
      endif
      if (varmax.gt.3.) then
        flag = 2
        print *,'qmdisco: coherent variance change ',varmax,' > 3.'
      else if (varmax.gt.2.) then
        flag = 1
      else
        flag=0
c        print *,'max. variance change:',hmax
      endif

      end subroutine

c----------------------------------------------------------------------

      subroutine qcnonstat (ui,vi,hdi,mxn,n,minred,maxrn
     &                     ,red,rnu,rnv,rns,flag)

c----------------------------------------------------------------------
c     Quality check:
c     Check stationarity of Wind
c     in : U Input            : real (mxn)
c          V Input            : real (mxn)
c          HeaDing of u Input : real (mxn)
c          MXN array dim.     : int
c          Number of data     : int
c          MIN REDuction      : real
c          MAX Rel iNcerase   : real
c     out: windspeed REDuction: real
c          Rel iNcerase u (||): real
c          Rel iNcerase v (|-): real
c          Rel iNceraSe vector: real
c          instationarity FLAG: int
c**********************************************************************

      implicit none

      integer i,mxn,n,flag,nq
      real minred,maxrn
      real ui(mxn),vi(mxn),hdi(mxn),uo,vo,hdu
      double precision sumx,sumy,sumxy,sumx2
      real uq,red,rns,rnu,rnv,xq,yq,a,du,dv
      real ugi,vgi,ugq,vgq,deg2rad,rho

!       print *,'qcnonstat'
      flag=0
      deg2rad = 3.14157/180.
c  calculate mean wind vector
      ugq = 0.
      vgq = 0.
      nq=0
      do i=1,n
c  use only non-nan values
        if (notnan(ui(i)).and.notnan(vi(i))) then
c  turn wind to east/north(input wind: u along leg to u east, v north)
          ugi = ui(i)*sin(deg2rad*hdi(i)) - vi(i)*cos(deg2rad*hdi(i))
          vgi = ui(i)*cos(deg2rad*hdi(i)) + vi(i)*sin(deg2rad*hdi(i))
c  add to mean vector	
          ugq = ugq + ugi
          vgq = vgq + vgi
          nq  =  nq + 1
        endif
      enddo
c  quit subroutine if no non-nan data
      if (nq.le.3) return
c  mean wind vector (opposite to wind direction!) and direction
      ugq=ugq/real(nq)
      vgq=vgq/real(nq)
      hdu = atan2(ugq,vgq)/deg2rad
c  average instantaneous wind
      uq = 0.
      do i=1,n
        if (notnan(ui(i)).and.notnan(vi(i))) then
          uq = uq + sqrt(ui(i)*ui(i) +vi(i)*vi(i))/float(nq)
        endif
      enddo
      red = sqrt(ugq*ugq+vgq*vgq) / uq
!       if (red.lt.minred) print *,'Speed reduction:',red

c  calculate alongwind relative nonstationarity
c  linear regression 
      sumx = 0.
      sumy = 0.
      sumxy = 0.
      sumx2 = 0.
      do i= 1,n
        if (notnan(ui(i)).and.notnan(vi(i))) then
          rho = deg2rad*( 90. - hdu + hdi(i))
          uo = ui(i)*sin(rho) - vi(i)*cos(rho)
          sumx = sumx + dble(i)
          sumy = sumy + dble(uo)
          sumxy =sumxy+ dble(i)*dble(uo)
          sumx2 =sumx2+ dble(i)*dble(i)
        endif
      enddo
      xq = sngl(sumx)/float(nq)
      yq = sngl(sumy)/float(nq)
      a  = sngl((sumxy-sumx*sumy/dble(nq))/(sumx2-sumx*sumx/dble(nq)))
!       print *,xq,yq,a
      du = float(nq)*a
      rnu = du / uq
!       if (rnu.gt.maxrn) print *,'alongwind relative nonstationarity:',rnu

c  calculate crosswind relative nonstationarity
c  linear regression 
      sumy = 0.
      sumxy = 0.
      do i= 1,n
        if (notnan(ui(i)).and.notnan(vi(i))) then
          rho = deg2rad*( 90. - hdu + hdi(i))
          vo = ui(i)*cos(rho) + vi(i)*sin(rho)
          sumy = sumy + dble(vo)
          sumxy =sumxy+ dble(i)*dble(vo)
        endif
      enddo
      yq = sngl(sumy)/float(nq)
      a  = sngl((sumxy-sumx*sumy/dble(nq))/(sumx2-sumx*sumx/dble(nq)))
!      print *,xq,yq,a
      dv = float(nq)*a
      rnv = dv / uq
!       if (rnv.gt.maxrn) print *,'crosswind relative nonstationarity:',rnv

c  vector wind relative nonstationarity
      rns = sqrt(du*du +dv*dv)/uq
!       if (rns.gt.maxrn) print *,'vector wind relative instationarity:',rns

c  set flag when needed
      if (    (red.lt.0.9)
     &    .or.(rnu.gt.0.5)
     &    .or.(rnv.gt.0.5)
     &    .or.(rns.gt.0.5)) then
        flag=1
!         print *,'qcnonstat: too insationary: red=',red
!      &         ,' ,rn_max=',max(rnu,rnv,rns)
      endif

      end subroutine

c----------------------------------------------------------------------

      subroutine qclagcor (data,wwnd,mxn,n,l,lcor,flag)

c----------------------------------------------------------------------
c     Quality check:
c     Check if hidden laag between w-WInd and data
c     in : DATA series        : real (mxn)
c          W-WiDN series      : real (mxn)
c          HeaDing of u Input : real (mxn)
c          MXN array dim.     : int
c          Number of data     : int
c     out: opt shift rec(imax): int
c          hidden lag FLAG    : int
c----------------------------------------------------------------------

      implicit none
      integer mxn,n,l
      real data(mxn),wwnd(mxn)
      integer flag
      real, parameter:: limit=0.10
      integer i,j,imax,nn,ip,l1(2),l2(2),l3(2)
      double precision sumx,sumy,sumxy,sumx2,sumy2,cov,sigx,sigy
      real r,rmax,rnul,lcor,rquit

!       print *,'qclagcr'
      flag=0
      rmax = 0
      imax = 0
      l1=(/0,-1/)
      l2=(/l,-l/)
      l3=(/1,-1/)
c loop over all lags
      pass: do ip=1,2
!        print *,'ip',ip,l1(ip),l2(ip),l3(ip)
       do i=l1(ip),l2(ip),l3(ip)
        sumx = 0.
        sumy = 0.
        sumx2= 0.
        sumy2= 0.
        sumxy= 0.
        nn=0
c compute each correlation
        do j=l+1,n-l
          if (notnan(data(j-i)).and.notnan(wwnd(j))) then
            sumx  = sumx  +dble(data(j-i))
            sumx2 = sumx2 +dble(data(j-i)*data(j-i))
            sumy  = sumy  +dble(wwnd(j))
            sumy2 = sumy2 +dble(wwnd(j)*wwnd(j))
            sumxy = sumxy +dble(data(j-i)*wwnd(j))
            nn=nn+1
          endif
        enddo
c compute correlations only if data are present
        if (nn.gt.2) then
          cov  = (sumxy-sumx*sumy/dble(nn))/dble(nn)
          sigx = sqrt((sumx2-sumx*sumx/dble(nn))/dble(nn-1))
          sigy = sqrt((sumy2-sumy*sumy/dble(nn))/dble(nn-1))
          r = sngl(cov/(sigx*sigy))
          if (abs(r).gt.rmax) then
            rmax = abs(r)
            imax = i
          endif
        else
          r=nan
        endif
!         print *,i,r,(r-rnul)/rnul,rmax
c remember zero-lag correlation only if data are present
        if (i.eq.0) then
          if (notnan(r)) then
            rnul = abs(r)
            rquit=rnul*(1.-limit)
!             print *,'quit below',rquit
          else
            rnul=nan
c quit subroutine if zero-lag correlation is nan
            return
          endif
        endif
c quit ip if lag correlation drops off
        if (i.ne.0.and.notnan(r)) then
          if (abs(r).lt.rquit) then
!             print *,'ip ',ip,' quit at',abs(i),' of ',l
            cycle pass
          endif
        endif
       enddo
      enddo pass
!       print *,'max response ratio: ',(rmax-rnul)/rnul,rmax,rnul
c compute index and flag
      if (notnan(rnul).and.notnan(rmax)) then
        lcor = (rmax-rnul)/rnul
        if (lcor.gt.0.10) then
          flag = 2
          print *,'qclagcor: response ratio too large:',lcor
          print *,'  best correlation at ',imax,'records shift :',rmax
        else
!           print *,'Lag response ratio ok:',lcor
!           print *,'  Best correlation at ',imax,'records shift :',rmax
        endif
      endif

      end subroutine

c----------------------------------------------------------------------

      subroutine qclimit (u,v,w,t,q,ppm,mxn,n
     &                   ,limu,limw,limtl,limth,limql,limqh,limcl,limch
     &                   ,flags)

c----------------------------------------------------------------------
c     Quality check:
c     Check if hidden lag between detrended w-WInd and detrended data
c     in : U-wind series      : real (mxn)
c          V-wind series      : real (mxn)
c          W-wind series      : real (mxn)
c          Temp.  series      : real (mxn)
c          Q spec. hum. series: real (mxn)
c          HeaDing of u Input : real (mxn)
c          MXN array dim.     : int
c          Number of data     : int
c          out of range FLAG  : logical
c----------------------------------------------------------------------

      implicit none
      integer mxn,n,i
      real uh,u(mxn),v(mxn),w(mxn),t(mxn),q(mxn),ppm(mxn)
      real limu,limw,limtl,limth,limql,limqh,limcl,limch
      integer flags(6)
      logical fail

!       print *,'qclimit'
      do i=1,n
        if(notnan(u(i)).and.notnan(v(i))) then
          uh = sqrt(u(i)*u(i)+v(i)*v(i))
          if (uh.gt.limu.and..not.fail) then
            fail = .true.
            flags(1)=2
            flags(2)=2
            print *,'qclimit: uh > ',limu,' m/s :',uh
          endif
        endif
        if(notnan(w(i))) then
          if (abs(w(i)).gt.limw.and..not.fail) then
            fail = .true.
            flags(3)=2
            print *,'qclimit: |w| > ',limw,' m/s :',w(i)
          endif
        endif
        if(notnan(t(i))) then
          if ((t(i).gt.limth).or.(t(i).lt.limtl).and..not.fail) then
            fail = .true.
            flags(4)=2
            print *,'qclimit: ',limtl,' .. t .. ',limth,' C:',t(i)
          endif
        endif
        if(notnan(q(i))) then
          if ((q(i).gt.limqh).or.(q(i).lt.limql).and..not.fail) then
            fail = .true.
            flags(5)=2
            print *,'qclimit: ',limql,' .. q .. ',limqh,' g/kg:',q(i)
          endif
        endif
        if(notnan(ppm(i))) then
          if ((ppm(i).gt.limch).or.(ppm(i).lt.limcl).and..not.fail)then
            fail = .true.
            flags(6)=2
            print *,'qclimit: ',limcl,' .. ppm(co2) .. ',limch
     &             ,' umol/mol:',ppm(i)
          endif
        endif
      enddo

      end subroutine


c----------------------------------------------------------------------
      end module ec_qcvm
c**********************************************************************
