c**********************************************************************
      module ec_qcext
      use ec_nan
      use ec_common, only: deg2rad
      use slatec_routines
c----------------------------------------------------------------------
c     Extended quality checks
c
c     v01 19.03.2011 from scratch
c----------------------------------------------------------------------
      contains

c----------------------------------------------------------------------

      subroutine qcratespike (data,mxn,n,mxrate,mxfr,f,rate,frac,flag)

c----------------------------------------------------------------------
c     Spike detection based on MAD (median absolute deviation)
c       based on the whole record (1 stdv approx 1.48 * 1 mad)
c       returns despiked data
c     in/out : DATA series                 : real (mxn)
c     in : MXN array dim.                  : int
c          Number of data                  : int
c          MaX charnge RATE (val-to-val)   : real
c          MaX FRACtion of spikes          : real
c          Fill (><0) or nan (=0)spikes    : int
c     out: FRACtion of spikes              : real
c          FLAG (0=good, 1=soft, 2=hard)   : integer
c----------------------------------------------------------------------

      implicit none
      integer mxn,n,f
      real data(mxn),mxrate,rate,mxfr,frac
      integer flag
      logical :: ok(mxn),spike(mxn)
      integer :: i,ii,li,nval,nspike,nremoved

!       print *,'qcchrate'
c find the not-nan values
      where (isnan(data))
        ok=.false.
      elsewhere
        ok=.true.
      endwhere
      nval=count(ok)
c find spikes
      rate=abs(data(2)-data(1))
      spike=.false.
      nspike=0
      nremoved=0
      do i=2,n-1
        rate=max(rate,abs(data(i+1)-data(i)))
        if (ok(i)
     &      .and.abs(data(i)-data(i-1)).gt.mxrate
! C. Rebmann: only value after jump is spike
!      &      .and.abs(data(i+1)-data(i)).gt.mxrate
!      &      .and.(data(i)-data(i-1))*(data(i+1)-data(i)).lt.0.
     &      ) then
          spike(i)=.true.
          nspike=nspike+1
        endif
      enddo
!       print *,'max rate found:',rate,'(limit:',mxrate,')'
c remove spikes
      li=0
      do i=1,n
        if ((ok(i).and..not.spike(i)).or.i.eq.n) then
          if (li.eq.0.and.i.eq.n) then
            data(1:n)=nan
!             print *,'qcratespike: WARNING no data '
            return
          elseif (li.eq.0.and.i.gt.1) then
            do ii=1,i
              if (spike(ii)) then
                if (f.ne.0) then
                  data(ii)=data(i)
                  nremoved=nremoved+1
                else
                  data(ii)=nan
                endif
              endif
            enddo
          elseif (li.le.i-1.and.i.eq.n) then
            do ii=li,n
              if (spike(ii)) then
                if (f.ne.0) then
                  data(ii)=data(li)
                  nremoved=nremoved+1
                else
                  data(ii)=nan
                endif
              endif
            enddo
          elseif (li.lt.i-1) then
            do ii=li+1,i-1
              if (spike(ii)) then
                if (f.ne.0) then
                  data(ii)=data(li)
     &                    +(data(i)-data(li))
     &                    *real(ii-li)/real(i-li)
                  nremoved=nremoved+1
                else
                  data(ii)=nan
                endif
            endif
            enddo
          endif
          li=i
        endif
      enddo
c flag if too many spikes
      frac=real(nspike)/real(nval)
!       print *,frac
      flag=0
      if (frac.gt.mxfr) then
        flag = 1
        print *,'qcratespike: numerous spikes :',nint(frac*100.),'%'
      endif
      if (nspike.gt.nremoved) then
        flag = 2
        print *,'qcratespike: WARNING not all spikes removed'
      endif
      end subroutine

c----------------------------------------------------------------------

      subroutine qcmadspike (data,mxn,n,der,limit,mxfr,f,frac,flag)

c----------------------------------------------------------------------
c     Spike detection based on MAD (median absolute deviation)
c       based on the whole record (1 stdv approx 1.48 * 1 mad)
c       returns despiked data
c     in/out : DATA series        : real (mxn)
c     in : MXN array dim.         : int
c          Number of data         : int
c          DERivative to apply    : int
c          LIMIT (max mad)        : real
c          MaX FRACtion of spikes : real
c     out: FRACtion of spikes     : real
c----------------------------------------------------------------------

      implicit none
      integer :: mxn,n
      real    :: data(mxn),limit,mxfr,frac
      integer :: der,f,flag

      real    :: values(mxn),diff(n),dat(n)
      logical :: ok(n),spike(n)
      real    :: median,mad
      integer :: i,ii,nval,li,nspike,nremoved,err,order(n)

!       print *,'qcmadspike'
! using slatec quicksort

c derive (drivative nan if data nan)
      if (der.eq.0) then
        values(1:n)=data(1:n)
      else if (der.gt.1) then
        do i=2,n
          if (notnan(data(i))
     &        .and.notnan(data(i-1))) then
            values(i)=data(i)-data(i-1)
          else
            values(i)=nan
          endif
        enddo
        if (notnan(values(n))) then
          values(n)=values(n-1)
        else
          values(n)=nan
        endif
      else if (der.eq.2) then
        do i=2,n-1
          if (notnan(data(i+1))
     &        .and.notnan(data(i))
     &        .and.notnan(data(i-1))) then
            values(i)=data(i+1)+data(i-1)-2*data(i)
          else
            values(i)=nan
          endif
        enddo
        if (notnan(values(1))) then
          values(1)=values(2)
        else
          values(1)=nan
        endif
        if (notnan(values(n))) then
          values(n)=values(n-1)
        else
          values(n)=nan
        endif
      else
        print *,'qcmadspike: WARNING desired derivative '
     &         ,der,'not implemented: skipping test'
        return
      endif
c find the not-nan values
      nval=0
      do i=1,n
        if (isnan(values(i))) then
          ok(i)=.false.
        else
          nval=nval+1
          dat(nval)=values(i)
          ok(i)=.true.
        endif
      enddo
      if (nval.le.2) then
!         print *,'qcmadspike: WARNING no values good'
        flag=0
        frac=0.
        return
      endif
c sort each non-nan value
      call spsort(dat(1:nval),nval,order(1:nval),2,err)
c     median = n odd -> center value
c             n even -> mean of two most central values
      median=(dat((nval+1)/2)+dat(nval/2))/2.
      diff=abs(dat-median)
      call spsort(diff(1:nval),nval,order(1:nval),2,err)
      mad=(diff((nval+1)/2)+diff(nval/2))/2.
!end variants
!       print *,'median,mad,threshold',median,mad,limit*mad
c find spikes
      spike=.false.
      nspike=0
      do i=1,n
        if (ok(i).and.abs(values(i)-median).gt.limit*mad) then
          spike(i)=.true.
          nspike=nspike+1
        endif
      enddo
c remove spikes
      nremoved=0
      li=0
      do i=1,n
        if ((ok(i).and..not.spike(i)).or.i.eq.n) then
          if (li.eq.0.and.i.gt.1) then
            do ii=1,i
              if (spike(ii)) then
                if (f.ne.0) then
                  data(ii)=data(i)
                else
                  data(ii)=nan
                endif
                spike(ii)=.false.
                nremoved=nremoved+1
              endif
            enddo
          elseif (i.eq.n) then
            do ii=li+1,n
              if (spike(ii)) then
                if (f.ne.0) then
                  data(ii)=data(li)
                else
                  data(ii)=nan
                endif
                spike(ii)=.false.
                nremoved=nremoved+1
              endif
            enddo
          elseif (li.lt.i-1) then
            do ii=li+1,i-1
              if (spike(ii)) then
                if (f.ne.0) then
                  data(ii)=data(li)
     &                    +(data(i)-data(li))
     &                    *real(ii-li)/real(i-li)
                else
                  data(ii)=nan
                endif
                spike(ii)=.false.
                nremoved=nremoved+1
              endif
            enddo
          endif
          li=i
        endif
      enddo
c flag if too many spikes
      frac=real(nspike)/real(nval)
      flag=0
!       print *,frac,nspike,nremoved
      if (frac.gt.mxfr) then
        flag = 1
        print *,'qcmadspike: numerous spikes :',nint(frac*100.),'%'
      endif
      if (nspike.gt.nremoved) then
        flag = 2
        print *,'qcmadspike: WARNING not all spikes removed'
     &         ,nspike-nremoved
        do i=1,n
          if (ok(i).and.spike(i)) print *,' >',i
        enddo
      endif
      end subroutine


c----------------------------------------------------------------------

      subroutine qcfwstat (dat1,dat2,mxn,n,nsub,mdif1,mdif2,diff,flag)

c----------------------------------------------------------------------
c     Stationarity Test after Forken & Wichura 1996:
c     in : DAT1 series (w)    : real (mxn)
c          DAT2 series (T,q,) : real (mxn)
c          MXN array dim.     : int
c          Number of data     : int
c          MaX Differnece     : real
c     out: Difference         : real
c          qualtiy FLAG       : int
c----------------------------------------------------------------------

      implicit none
      integer :: mxn,n,nsub
      real    :: dat1(mxn),dat2(mxn),mdif1,mdif2,diff
      integer :: flag

      integer :: il(nsub),ir(nsub),nv(nsub)
     &          ,i,j
      real    :: x(nsub),y(nsub),xy(nsub)
     &          ,covi(nsub),com,coo
      logical :: ok(n)

!       print *,'qcfwstat'
c determine the subrecords
      do i=1,nsub
        ir(i)=i*(n/nsub)
      enddo
      il(1)=1
      do i=2,nsub
        il(i)=ir(i-1)+1
      enddo
c find the not-nan values
      where (.not.isnan(dat1(1:n)).and..not.isnan(dat2(1:n)))
        ok=.true.
      elsewhere
        ok=.false.
      endwhere
c caculate subrecord variances
      x=0.
      y=0.
      xy=0.
      nv=0
      do i=1,nsub
        do j=il(i),ir(i)
          if (ok(j)) then
            x(i) =x(i) +dat1(j)
            y(i) =y(i) +dat2(j)
            xy(i)=xy(i)+dat1(j)*dat2(j)
            nv(i)=nv(i)+1
          endif
        enddo
        covi(i)=1./real(nv(i)-1)*(xy(i)-(x(i)*y(i))/real(nv(i)))
      enddo
      com=sum(covi)/real(nsub)
c calculate full-record covariance (after F&w 1996, NOT F&etal.2004)
      coo=1./real(sum(nv)-1)*(sum(xy)-sum(x)*sum(y)/real(sum(nv)))
      diff=abs((com-coo)/coo)
c flag if too large differnces
      if (diff.gt.mdif1) then
        flag = 1
!         print *,'qcfwstat: difference elevated  :',100.*diff,'%'
      endif
      if (diff.gt.mdif2) then
        flag = 2
        print *,'qcfwstat: difference too large :',100.*diff,'%'
      endif
      end subroutine


c----------------------------------------------------------------------

      subroutine qccotrend (dat1,dat2,mxn,n,mxdiff,diff,flag)

c----------------------------------------------------------------------
c     Stationarity Test for influence of trends
c     in : DAT1 series (w)    : real (mxn)
c          DAT2 series (T,q,) : real (mxn)
c          MXN array dim.     : int
c          Number of data     : int
c          MaX Differnece     : real
c     out: Difference         : real
c          qualtiy FLAG       : int
c----------------------------------------------------------------------

      implicit none
      integer :: mxn,n
      real    :: dat1(mxn),dat2(mxn),mxdiff,diff
      integer :: flag

      integer :: i,k,l,nv(2),nc
      real    :: dat(2,n),off(2,2),fac(2,2)
      double precision :: x,y,x2,xy
      double precision :: cov(2)

!       print *,'qccotrend'
      dat(1,1:n)=dat1(1:n)
      dat(2,1:n)=dat2(1:n)
c linear regressions
      do k=1,2
        x=0.
        y=0.
        x2=0.
        xy=0.
        nv(k)=0
        do i=1,n
          if (.not.isnan(dat(k,i))) then
            x =x +dble(i)
            x2=x2+dble(i)*dble(i)
            y =y +dat(k,i)
            xy=xy+dat(k,i)*dble(i)
            nv(k)=nv(k)+1
          endif
        enddo
        if (nv(k).le.2)then
          print *,'qccotrend: WARNING not enough data !'
          diff=0.
          flag=0
          return
        endif
        x =x /dble(nv(k))
        x2=x2/dble(nv(k))
        y =y /dble(nv(k))
        xy=xy/dble(nv(k))
        fac(k,1)=real((xy-x*y)/(x2-x*x))
        off(k,1)=real(y-((xy-x*y)/(x2-x*x))*x)
        fac(k,2)=0.
        off(k,2)=real(y)
      enddo
!       print *,off
!       print *,fac
c calculate covariances (1=detrended,2=minus-mean)
      do l=1,2
        x=0.
        y=0.
        xy=0.
        nc=0
        do i=1,n
          if (.not.isnan(dat(1,i)).and..not.isnan(dat(2,i))) then
            nc=nc+1
            x =x +(dat(1,i)-(off(1,l)+fac(1,l)*real(i)))
            y =y +(dat(2,i)-(off(2,l)+fac(2,l)*real(i)))
            xy=xy+(dat(1,i)-(off(1,l)+fac(1,l)*real(i)))
     &           *(dat(2,i)-(off(2,l)+fac(2,l)*real(i)))
          endif
          cov(l)=1./real(nc-1)*(real(xy-(x+y))/real(nc))
        enddo
      enddo
c flag if too many spikes
      diff = real((cov(2)-cov(1))/cov(2))
!       print *,diff,cov(1),cov(2)
      flag = 0
      if (abs(diff).gt.mxdiff) then
        flag = 2
        print *,'qccotrend: difference too large :',100.*diff,'%'
      endif
      end subroutine

c----------------------------------------------------------------------

      subroutine qcbeta (data,mxn,n,tol,det,dev,param,flag)

c----------------------------------------------------------------------
c     Check if higher moments are in range
c     in : DATA series        : real (mxn)
c          MXN array dim.     : int
c          Number of data     : int
c          tol                : real
c          det                : logical
c     out: flag  : int
c          dev   : real
c          param : real(4)
c----------------------------------------------------------------------
c     param can be used to estimate the pdf of data:
c     pdf(x)=G(p)*G(q)/G(p+q)*(x-min)**(p-1)*(max-x)**(q-1)
c     where
c     G = the Gamma function,
c     p = param(1), q = param(2),
c     min = param(3), max = param(4).
c     min and max can also be used for comparison with the actual
c     sample min and max of x, or boundary-layer min & max
c     Note:
c     pdf                           r       rootterm
c     lowest possible kurt          0       >0
c     beta                          >0      >0
c     gaussian, border beta/lepto   1/0     1/0
c     more leptokurtic than beta    <0      nan
c----------------------------------------------------------------------
!        use ec_nan

       implicit none
       integer, intent (in) :: mxn,n
       real, intent (in)    :: tol
       logical, intent(in)  :: det
       real, intent (inout) :: data(mxn)
       integer, intent (out):: flag
       real, intent (out)   :: dev
       real, intent (out)   :: param(4)
       integer          :: i,nv
       double precision :: sumx,sumy,sumx2,sumxy,d2sum,d3sum,d4sum
       real             :: xq,yq,a,diff,skew,kurt
       real             :: r, rootterm, helpparam(2), range
       logical          :: ok(mxn)

!        print *,'qcbeta'
       flag=0
c  create non-nan mask
       where (.not.isnan(data))
         ok=.true.
       elsewhere
         ok=.false.
       endwhere
       if (count(ok).le.5) then
!         print *, 'ERROR: qchimom: too many NAN data'
         flag=1
         dev=nan
         param=(/ nan, nan, nan, nan /)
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
         sumx  = sumx + dble(i)
         sumy  = sumy + dble(data(i))
         sumxy = sumxy+ dble(i)*dble(data(i))
         sumx2 = sumx2+ dble(i)*dble(i)
         nv=nv+1
        endif
       enddo
       xq = sngl(sumx)/float(nv)
       yq = sngl(sumy)/float(nv)
       a  = sngl((sumxy-sumx*sumy/dble(nv))/(sumx2-sumx*sumx/dble(nv)))
c Detrending may be disabled since then param might be more meaningful
       if (.NOT.(det)) Then
         a = 0.
       endif
c  calculate difference terms of higher moments
       d2sum = 0.
       d3sum = 0.
       d4sum = 0.
       do i= 1,n
        if (ok(i)) then
         diff  = data(i)- ( yq + (float(i)-xq)*a)
         d2sum = d2sum+dble(diff*diff)
         d3sum = d3sum+dble(diff*diff*diff)
         d4sum = d4sum+dble(diff*diff*diff*diff)
        endif
       enddo
c skewness, kurtosis
       skew = (sngl(d3sum)/float(nv))/(sqrt(sngl(d2sum)/float(nv))**3)
       kurt = (sngl(d4sum)/float(nv))/((sngl(d2sum)/float(nv))**2)
!        write(*,*) skew, kurt !!!
c test criteria
c if skew=0, dev indicates kurt deviation from Gaussian
c else dev indicates deviation from borderline beta - gamma
        dev=kurt-(3.+1.5*skew)
        param=(/ nan, nan, nan, nan /)
        if (dev>=0) then
c pdf more leptokurtic than a beta distribution
c (limiting case at skew=0: Gaussian)
          flag = 1
          r = nan
          rootterm = nan
          helpparam = (/ nan, nan /)
c even more leptokurtic than user-defined tolerance?
          if (dev>tol) then
            flag = 2
            print *,'qcbeta: too leptokurtic :',dev
          endif
          else
c calculate parameters of beta distribution, if possible
          r = 6.*(kurt-skew**2-1.)/(6.+3.*skew**2-2.*kurt)
          rootterm = (r+2.)**2*skew**2+16.*(r+1.)
          rootterm = (r+2.)*sqrt(skew**2/rootterm)
          helpparam(1) = r/2.*(1.+rootterm)
          helpparam(2) = r/2.*(1.-rootterm)
          if (skew>0) then
            param(1) = minval(helpparam)
            param(2) = maxval(helpparam)
          else
            param(1) = maxval(helpparam)
            param(2) = minval(helpparam)
          endif
          range=sqrt((param(1)+param(2)+1.)/(param(1)*param(2)))
          range=range*(sngl(d2sum)/float(nv))*(param(1)+param(2))
          param(3) = yq-range*param(1)/(param(1)+param(2))
          param(4) = param(3)+range
          if ((param(1).LT.1.).AND.(param(2).LT.1.)) then
c bimodal (U-shaped) beta distribution
c probably indicates jump in timeseries of data
            flag = 2
            print *,'qcbeta: bimodal distribution :',param(1),param(2)
          elseif ((param(1).LT.1.).OR.(param(2).LT.1.)) then
c J-shaped beta distribution:
c strongly non-gaussian but still may be ok
            flag = 1
          else
c unimodal, similar-to-gaussian beta distribution
            flag = 0
          endif
        endif
c
      end subroutine

c----------------------------------------------------------------------

      subroutine qcvarstat (data,mxn,n,l,varlim,varmax,flag)

c----------------------------------------------------------------------
c     Quality check:
c     Detect Discontinuities in varianceblablablablabbkbkjkljgjjlghl
c     in : DATA series        : real (mxn)
c          MXN array dim.     : int
c          Number of data     : int
c          L Haar window width: int
c          VARiance change LIM: real
c     out: VARiance MAX value : real
c          Instationarity FLAG: int
c----------------------------------------------------------------------
      implicit none
      integer mxn,n,l
      real data(mxn),varlim
      integer flag

      integer i,il,ir,j,ln,rn
      real stdv
      real varl,varr,varrat,varmax
      double precision lx,lx2,rx,rx2
      logical ok(mxn)

!       print *,'qcvarstat'
      flag=0
      varmax=0.
c  create non-nan mask
      where (.not.isnan(data))
        ok=.true.
      elsewhere
        ok=.false.
      endwhere
      if (count(ok).le.5) then
        print *, 'qcvarstat: WARNING: too many NAN data'
        return
      endif
c calculate mean and stdv and range
      stdv = stdv_nan(data(1:n))
c initialize subwindow variance
      i=l/2
      il = 1
      ir = l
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
c loop data
      do i=1+l/2,n-l/2
        il = i-l/2+1
        ir = i+l/2
c do quick subwindow variances with nan removal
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
      if (varmax.gt.varlim) then
        flag = 2
        print *,'qmvarstat: variance change ',varmax,' > ',varlim
      else
        flag=0
c        print *,'max. variance change:',varmax
      endif

      end subroutine

c----------------------------------------------------------------------

      subroutine qcfturb (dat1,dat2,mxn,n,l,ftmin1,ftmin2,fturb,flag)

c----------------------------------------------------------------------
c     Stationarity Test after Forken & Wichura 1996:
c     in : DAT1 series (w)    : real (mxn)
c          DAT2 series (T,q,) : real (mxn)
c          MXN array dim.     : int
c          Number of data     : int
c          subwindow Length   : real
c          F_Turb min. soft fl: real
c          F_Turb min. hard fl: real
c     out: F_TURB             : real
c          qualtiy FLAG       : int
c----------------------------------------------------------------------

      implicit none
      integer :: mxn,n,l
      real    :: dat1(mxn),dat2(mxn),ftmin1,ftmin2,fturb
      integer :: flag

      integer :: il(n),ir(n),nv(n)
     &          ,i,j,nsub,need,in
      real    :: x(n),y(n),xy(n)
     &          ,covi(n),cova(n)
     &          ,covsum,cumsum,ft,flrat
      logical :: ok(n),free(n)

!       print *,'qcfturb'
c fraction of total flux used as threshold
      flrat=0.90
c determine the subrecords
      if (l.le.0) then
        print *, 'qcfturb: WARNING: subwindow too short'
        return
      endif
      nsub=n/l
      if (nsub.le.2) then
        print *, 'qcfturb: WARNING: not enough data'
        return
      endif
      do i=1,nsub
        il(i)=1+(i-1)*l
        ir(i)=i*l
      enddo
c find the not-nan values
      where (.not.isnan(dat1(1:n)).and..not.isnan(dat2(1:n)))
        ok=.true.
      elsewhere
        ok=.false.
      endwhere
c caculate subrecord variances and their sum
      x=0.
      y=0.
      xy=0.
      nv=0
      covi=0.
      cova=0.
      free=.false.
      do i=1,nsub
        do j=il(i),ir(i)
          if (ok(j)) then
            x(i) =x(i) +dat1(j)
            y(i) =y(i) +dat2(j)
            xy(i)=xy(i)+dat1(j)*dat2(j)
            nv(i)=nv(i)+1
          endif
        enddo
        if (nv(i).gt.1) then
          covi(i)=1./real(nv(i)-1)*(xy(i)-(x(i)*y(i))/real(nv(i)))
        else
          covi(i)=0.
        endif
        cova(i)=abs(covi(i))
        free(i)=.true.
      enddo
      covsum=sum(covi,free)
      if (covsum.eq.0) then
        print *, 'qcfturb: WARNING: not enough covariances'
        return
      endif
c sum subrecord covariances, statring with the largest amounts
c and remember when 90% of full-record value are reached
      need=1
      cumsum=0
      do i=1,nsub
        in=maxloc(cova,1,free)
        in=i
        free(in)=.false.
        cumsum=cumsum+covi(in)
        if (cumsum/covsum.lt.flrat) then
          need=i
        endif
!         print *,i,cumsum/covsum,need
      enddo
      ft=real(need)/real(nsub)
      fturb=min(1.0,ft/flrat)
c flag if too large differnces
      if (fturb.lt.ftmin1) then
        flag = 1
      endif
      if (fturb.lt.ftmin2) then
        flag = 2
        print *,'qcfturb: turbulence too intermittent :',100.*fturb,'%'
      endif
      end subroutine

c----------------------------------------------------------------------
c
      subroutine dolagcor (uwnd,vwnd,wwnd,posson,posdat,uyaw,xyaw
     &                    ,mxn,n,l,dt,data,tshift)
c
c----------------------------------------------------------------------
c     Do lag correction:
c     find shift for maximum correlation and then
c     shift data to a lag that corresponds to the eddy-travel time
c     between anemometer and scalar sensor
c     in : U-WiND series      : real (mxn)
c          v-WiND series      : real (mxn)
c          W-WiND series      : real (mxn)
c          POSition SONic     : real (3)
c          POSition DATa sensr: real (3)
c          U-wind HeaDinG     : real
c          X-coord. HeaDinG   : real
c          MXN array dim.     : int
c          Number of data     : int
c          max. Lag (rec)     : int
c          Delta Time of data : real
c     i/o: scalar DATA        : real (mxn)
c     out: shIft for MAX.cor. : int
c          shIft for sepearat.: int
c----------------------------------------------------------------------
c
      implicit none
      integer,intent(in)   :: mxn,n,l
      real,intent(in)      :: uwnd(mxn),vwnd(mxn),wwnd(mxn)
      real,intent(in)      :: posson(3),posdat(3),uyaw,xyaw,dt
      real,intent(inout)   :: data(mxn)
c
      real, parameter      :: limit=0.10
      integer              :: i,j,imax,nn,ip,l1(2),l2(2),l3(2)
      integer              :: isep,shift
      double precision     :: sumx,sumy,sumxy,sumx2,sumy2,cov,sigx,sigy
      real                 :: r,rmax,rnul,rquit
      real                 :: umean,vmean,ugeo,vgeo,phi
      real                 :: dx,dy,dxgeo,dygeo
      real                 :: sep,wsep,tsep,tshift
c
c      print *,'dolagcor'
      rquit=0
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
          imax=0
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
        else
c quit ip if lag correlation drops off
          if (notnan(r).and.abs(r).lt.rquit) then
!             print *,'ip ',ip,' quit at',abs(i),' of ',l
            cycle pass
          endif
        endif
       enddo
      enddo pass
      print *,'  max response ratio: ',(rmax-rnul)/rnul,rmax,rnul
      print *,'  corresponding shift: ',imax*dt,' s or ',imax,' rec'
c compute expected lag due to wind
c     mean wind
      umean=mean_nan(uwnd(1:n))
      vmean=mean_nan(vwnd(1:n))
c     mean wind in geographic corrdinates
      phi=uyaw+180.
      ugeo=sin(phi*deg2rad)*umean-cos(phi*deg2rad)*vmean
      vgeo=cos(phi*deg2rad)*umean+sin(phi*deg2rad)*vmean
c     sensor separation (anemometer to scalar)
      dx=posdat(1)-posson(1)
      dy=posdat(2)-posson(2)
c     sensor separation in geographic corrdinates
      dxgeo=sin(xyaw*deg2rad)*dx-cos(xyaw*deg2rad)*dy
      dygeo=cos(xyaw*deg2rad)*dx+sin(xyaw*deg2rad)*dy
c     sensor separation direction unity vector
      sep=sqrt(dxgeo**2+dygeo**2)
      dxgeo=dxgeo/sep
      dygeo=dygeo/sep
c     scalar product is wind speed compunent along separation
      wsep=-ugeo*dxgeo-vgeo*dygeo
      tsep=sep/wsep
      isep=nint(tsep/dt)
      print *,'  mean wind: '
     &       ,sqrt(ugeo**2+vgeo**2),' m/s from '
     &       ,nint(mod(180.+ATAN2(ugeo,vgeo)/deg2rad,360.)),' deg'
      print *,'  mean wind along separation: ',wsep,' m/s'
      print *,'  corresponding shift: ',tsep,' s or ',isep,' rec'
c apply correction
!       shift=isep+imax
      shift=imax-isep
      print *,'  shift applied      : ',shift*dt,' s or ',shift,' rec'
      if (shift.gt.0) then
        data(1+shift:n)=data(1:n-shift)
      elseif (shift.lt.0) then
        data(1:n+shift)=data(1-shift:n)
      endif
c output
      tshift=dt*shift
      end subroutine

c--c----------------------------------------------------------------------
      end module ec_qcext
c**********************************************************************
