!**********************************************************************

! Code converted using TO_F90 by Alan Miller
! Date: 2016-03-22  Time: 17:18:47

module ec_qcext
use ec_nan
use ec_common !, only: deg2rad,str,log_critical,log_warning
use slatec_routines
!----------------------------------------------------------------------
!     Extended quality checks

!     v01 19.03.2011 from scratch
!----------------------------------------------------------------------
contains

!----------------------------------------------------------------------

SUBROUTINE qcratespike (DATA,mxn,n,mxrate,mxfr,f,rate,frac,flag)

!----------------------------------------------------------------------
!     Spike detection based on MAD (median absolute deviation)
!       based on the whole record (1 stdv approx 1.48 * 1 mad)
!       returns despiked data
!     in/out : DATA series                 : real (mxn)
!     in : MXN array dim.                  : int
!          Number of data                  : int
!          MaX charnge RATE (val-to-val)   : real
!          MaX FRACtion of spikes          : real
!          Fill (><0) or nan (=0)spikes    : int
!     out: FRACtion of spikes              : real
!          FLAG (0=good, 1=soft, 2=hard)   : integer
!----------------------------------------------------------------------

IMPLICIT NONE
INTEGER :: mxn,n,f
REAL :: DATA(mxn),mxrate,rate,mxfr,frac
INTEGER :: flag
LOGICAL :: ok(mxn),spike(mxn)
INTEGER :: i,ii,li,nval,nspike,nremoved

CALL log_insane('qcratespike')
! find the not-nan values
where (isnan(DATA))
ok=.false.
elsewhere
ok=.true.
endwhere
nval=count(ok)
! find spikes
rate=ABS(DATA(2)-DATA(1))
spike=.false.
nspike=0
nremoved=0
DO i=2,n-1
  rate=MAX(rate,ABS(DATA(i+1)-DATA(i)))
  IF (ok(i) .AND.ABS(DATA(i)-DATA(i-1)) > mxrate &
! C. Rebmann: only value after jump is spike
!      &      .and.abs(data(i+1)-data(i)).gt.mxrate
!      &      .and.(data(i)-data(i-1))*(data(i+1)-data(i)).lt.0.  &
  ) THEN
  spike(i)=.true.
  nspike=nspike+1
END IF
END DO
CALL log_insane('[qcratespike] max rate found:'//rstr(rate)// &
                '(limit:'//rstr(mxrate)//')')
! remove spikes
li=0
DO i=1,n
  IF ((ok(i).AND..NOT.spike(i)).OR.i == n) THEN
    IF (li == 0.AND.i == n) THEN
      DATA(1:n)=nan
CALL log_insane('[qcratespike] WARNING no data ')
      RETURN
    ELSE IF (li == 0.AND.i > 1) THEN
      DO ii=1,i
        IF (spike(ii)) THEN
          IF (f /= 0) THEN
            DATA(ii)=DATA(i)
            nremoved=nremoved+1
          ELSE
            DATA(ii)=nan
          END IF
        END IF
      END DO
    ELSE IF (li <= i-1.AND.i == n) THEN
      DO ii=li,n
        IF (spike(ii)) THEN
          IF (f /= 0) THEN
            DATA(ii)=DATA(li)
            nremoved=nremoved+1
          ELSE
            DATA(ii)=nan
          END IF
        END IF
      END DO
    ELSE IF (li < i-1) THEN
      DO ii=li+1,i-1
        IF (spike(ii)) THEN
          IF (f /= 0) THEN
            DATA(ii)=DATA(li) +(DATA(i)-DATA(li))  &
                *REAL(ii-li)/REAL(i-li)
            nremoved=nremoved+1
          ELSE
            DATA(ii)=nan
          END IF
        END IF
      END DO
    END IF
    li=i
  END IF
END DO
! flag if too many spikes
frac=REAL(nspike)/REAL(nval)
flag=0
IF (frac > mxfr) THEN
  flag = 1
  CALL log_debug('[qcratespike] numerous spikes :'//istr(nint(frac*100.))//'%')
ELSE
  CALL log_insane('[qcratespike] spikes :'//istr(nint(frac*100.))//'%')
END IF
IF (nspike > nremoved) THEN
  flag = 2
  CALL log_warning('[qcratespike]  not all spikes removed')
END IF
END SUBROUTINE

!----------------------------------------------------------------------

SUBROUTINE qcmadspike (DATA,mxn,n,der,limit,mxfr,f,frac,flag)

!----------------------------------------------------------------------
!     Spike detection based on MAD (median absolute deviation)
!       based on the whole record (1 stdv approx 1.48 * 1 mad)
!       returns despiked data
!     in/out : DATA series        : real (mxn)
!     in : MXN array dim.         : int
!          Number of data         : int
!          DERivative to apply    : int
!          LIMIT (max mad)        : real
!          MaX FRACtion of spikes : real
!     out: FRACtion of spikes     : real
!----------------------------------------------------------------------

IMPLICIT NONE
INTEGER :: mxn,n
REAL    :: DATA(mxn),limit,mxfr,frac
INTEGER :: der,f,flag

REAL    :: values(mxn),diff(n),dat(n)
LOGICAL :: ok(n),spike(n)
REAL    :: median,mad
INTEGER :: i,ii,nval,li,nspike,nremoved,ERR,order(n)

CALL log_insane('qcmadspike')
! using slatec quicksort

! derive (drivative nan if data nan)
IF (der == 0) THEN
  values(1:n)=DATA(1:n)
ELSE IF (der > 1) THEN
  DO i=2,n
    IF (notnan(DATA(i)) .AND.notnan(DATA(i-1))) THEN
      values(i)=DATA(i)-DATA(i-1)
    ELSE
      values(i)=nan
    END IF
  END DO
  IF (notnan(values(n))) THEN
    values(n)=values(n-1)
  ELSE
    values(n)=nan
  END IF
ELSE IF (der == 2) THEN
  DO i=2,n-1
    IF (notnan(DATA(i+1)) .AND.notnan(DATA(i))  &
          .AND.notnan(DATA(i-1))) THEN
      values(i)=DATA(i+1)+DATA(i-1)-2*DATA(i)
    ELSE
      values(i)=nan
    END IF
  END DO
  IF (notnan(values(1))) THEN
    values(1)=values(2)
  ELSE
    values(1)=nan
  END IF
  IF (notnan(values(n))) THEN
    values(n)=values(n-1)
  ELSE
    values(n)=nan
  END IF
ELSE
  CALL log_warning('[qcmadspike]  desired derivative '//  &
      istr(der)//'not implemented: skipping test')
  RETURN
END IF
! find the not-nan values
nval=0
DO i=1,n
  IF (isnan(values(i))) THEN
    ok(i)=.false.
  ELSE
    nval=nval+1
    dat(nval)=values(i)
    ok(i)=.true.
  END IF
END DO
IF (nval <= 2) THEN
CALL log_insane('[qcmadspike] WARNING no values good')
  flag=0
  frac=0.
  RETURN
END IF
! sort each non-nan value
CALL spsort(dat(1:nval),nval,order(1:nval),2,ERR)
!     median = n odd -> center value
!             n even -> mean of two most central values
median=(dat((nval+1)/2)+dat(nval/2))/2.
diff=ABS(dat-median)
CALL spsort(diff(1:nval),nval,order(1:nval),2,ERR)
mad=(diff((nval+1)/2)+diff(nval/2))/2.
!end variants
CALL log_insane('[qcmadspike] median,mad,threshold = '//rstr(median)// &
                ', '//rstr(mad)//', '//rstr(limit*mad))
! find spikes
spike=.false.
nspike=0
DO i=1,n
  IF (ok(i).AND.ABS(values(i)-median) > limit*mad) THEN
    spike(i)=.true.
    nspike=nspike+1
  END IF
END DO
! remove spikes
nremoved=0
li=0
DO i=1,n
  IF ((ok(i).AND..NOT.spike(i)).OR.i == n) THEN
    IF (li == 0.AND.i > 1) THEN
      DO ii=1,i
        IF (spike(ii)) THEN
          IF (f /= 0) THEN
            DATA(ii)=DATA(i)
          ELSE
            DATA(ii)=nan
          END IF
          spike(ii)=.false.
          nremoved=nremoved+1
        END IF
      END DO
    ELSE IF (i == n) THEN
      DO ii=li+1,n
        IF (spike(ii)) THEN
          IF (f /= 0) THEN
            DATA(ii)=DATA(li)
          ELSE
            DATA(ii)=nan
          END IF
          spike(ii)=.false.
          nremoved=nremoved+1
        END IF
      END DO
    ELSE IF (li < i-1) THEN
      DO ii=li+1,i-1
        IF (spike(ii)) THEN
          IF (f /= 0) THEN
            DATA(ii)=DATA(li) +(DATA(i)-DATA(li))  &
                *REAL(ii-li)/REAL(i-li)
          ELSE
            DATA(ii)=nan
          END IF
          spike(ii)=.false.
          nremoved=nremoved+1
        END IF
      END DO
    END IF
    li=i
  END IF
END DO
! flag if too many spikes
frac=REAL(nspike)/REAL(nval)
flag=0
IF (frac > mxfr) THEN
  flag = 1
  CALL log_debug('[qcmadspike] numerous spikes :'//istr(nint(frac*100.))//'%')
ELSE
  CALL log_insane('[qcmadspike] spikes :'//istr(nint(frac*100.))//'%')
END IF
IF (nspike > nremoved) THEN
  flag = 2
  CALL log_warning('[qcmadspike]  not all spikes removed'//istr(nspike-nremoved))
  DO i=1,n
    IF (ok(i).AND.spike(i)) CALL log_debug(' >'//istr(i))
  END DO
END IF
END SUBROUTINE


!----------------------------------------------------------------------

SUBROUTINE qcfwstat (dat1,dat2,mxn,n,nsub,mdif1,mdif2,diff,flag)

!----------------------------------------------------------------------
!     Stationarity Test after Forken & Wichura 1996:
!     in : DAT1 series (w)    : real (mxn)
!          DAT2 series (T,q,) : real (mxn)
!          MXN array dim.     : int
!          Number of data     : int
!          MaX Differnece     : real
!     out: Difference         : real
!          qualtiy FLAG       : int
!----------------------------------------------------------------------

IMPLICIT NONE
INTEGER :: mxn,n,nsub
REAL    :: dat1(mxn),dat2(mxn),mdif1,mdif2,diff
INTEGER :: flag

INTEGER :: il(nsub),ir(nsub),nv(nsub) ,i,j
REAL    :: x(nsub),y(nsub),xy(nsub) ,covi(nsub),com,coo
LOGICAL :: ok(n)

CALL log_insane('qcfwstat')
! determine the subrecords
DO i=1,nsub
  ir(i)=i*(n/nsub)
END DO
il(1)=1
DO i=2,nsub
  il(i)=ir(i-1)+1
END DO
! find the not-nan values
where (.NOT.isnan(dat1(1:n)).AND..NOT.isnan(dat2(1:n)))
ok=.true.
elsewhere
ok=.false.
endwhere
! caculate subrecord variances
x=0.
y=0.
xy=0.
nv=0
DO i=1,nsub
  DO j=il(i),ir(i)
    IF (ok(j)) THEN
      x(i) =x(i) +dat1(j)
      y(i) =y(i) +dat2(j)
      xy(i)=xy(i)+dat1(j)*dat2(j)
      nv(i)=nv(i)+1
    END IF
  END DO
  covi(i)=1./REAL(nv(i)-1)*(xy(i)-(x(i)*y(i))/REAL(nv(i)))
END DO
com=sum(covi)/REAL(nsub)
! calculate full-record covariance (after F&w 1996, NOT F&etal.2004)
coo=1./REAL(sum(nv)-1)*(sum(xy)-sum(x)*sum(y)/REAL(sum(nv)))
diff=ABS((com-coo)/coo)
! flag if too large differnces
IF (diff > mdif1) THEN
  flag = 1
CALL log_insane('[qcfwstat] difference elevated  :'//rstr(100.*diff)//'%')
END IF
IF (diff > mdif2) THEN
  flag = 2
  CALL log_debug('[qcfwstat] difference too large :'//rstr(100.*diff)//'%')
END IF
END SUBROUTINE


!----------------------------------------------------------------------

SUBROUTINE qccotrend (dat1,dat2,mxn,n,mxdiff,diff,flag)

!----------------------------------------------------------------------
!     Stationarity Test for influence of trends
!     in : DAT1 series (w)    : real (mxn)
!          DAT2 series (T,q,) : real (mxn)
!          MXN array dim.     : int
!          Number of data     : int
!          MaX Differnece     : real
!     out: Difference         : real
!          qualtiy FLAG       : int
!----------------------------------------------------------------------

IMPLICIT NONE
INTEGER :: mxn,n
REAL    :: dat1(mxn),dat2(mxn),mxdiff,diff
INTEGER :: flag

INTEGER :: i,k,l,nv(2),nc
REAL    :: dat(2,n),off(2,2),fac(2,2)
DOUBLE PRECISION :: x,y,x2,xy
DOUBLE PRECISION :: cov(2)

CALL log_insane('qccotrend')
dat(1,1:n)=dat1(1:n)
dat(2,1:n)=dat2(1:n)
! linear regressions
DO k=1,2
  x=0.
  y=0.
  x2=0.
  xy=0.
  nv(k)=0
  DO i=1,n
    IF (.NOT.isnan(dat(k,i))) THEN
      x =x +DBLE(i)
      x2=x2+DBLE(i)*DBLE(i)
      y =y +dat(k,i)
      xy=xy+dat(k,i)*DBLE(i)
      nv(k)=nv(k)+1
    END IF
  END DO
  IF (nv(k) <= 2)THEN
    CALL log_warning('[qccotrend]  not enough data !')
    diff=0.
    flag=0
    RETURN
  END IF
  x =x /DBLE(nv(k))
  x2=x2/DBLE(nv(k))
  y =y /DBLE(nv(k))
  xy=xy/DBLE(nv(k))
  fac(k,1)=REAL((xy-x*y)/(x2-x*x))
  off(k,1)=REAL(y-((xy-x*y)/(x2-x*x))*x)
  fac(k,2)=0.
  off(k,2)=REAL(y)
END DO
! calculate covariances (1=detrended,2=minus-mean)
DO l=1,2
  x=0.
  y=0.
  xy=0.
  nc=0
  DO i=1,n
    IF (.NOT.isnan(dat(1,i)).AND..NOT.isnan(dat(2,i))) THEN
      nc=nc+1
      x =x +(dat(1,i)-(off(1,l)+fac(1,l)*REAL(i)))
      y =y +(dat(2,i)-(off(2,l)+fac(2,l)*REAL(i)))
      xy=xy+(dat(1,i)-(off(1,l)+fac(1,l)*REAL(i)))  &
          *(dat(2,i)-(off(2,l)+fac(2,l)*REAL(i)))
    END IF
    cov(l)=1./REAL(nc-1)*(REAL(xy-(x+y))/REAL(nc))
  END DO
END DO
! flag if too many spikes
diff = REAL((cov(2)-cov(1))/cov(2))
!       print *,diff,cov(1),cov(2)
flag = 0
IF (ABS(diff) > mxdiff) THEN
  flag = 2
  CALL log_debug('[qccotrend] difference too large :'//rstr(100.*diff)//'%')
END IF
END SUBROUTINE

!----------------------------------------------------------------------

SUBROUTINE qcbeta (DATA,mxn,n,tol,det,dev,param,flag)

!----------------------------------------------------------------------
!     Check if higher moments are in range
!     in : DATA series        : real (mxn)
!          MXN array dim.     : int
!          Number of data     : int
!          tol                : real
!          det                : logical
!     out: flag  : int
!          dev   : real
!          param : real(4)
!----------------------------------------------------------------------
!     param can be used to estimate the pdf of data:
!     pdf(x)=G(p)*G(q)/G(p+q)*(x-min)**(p-1)*(max-x)**(q-1)
!     where
!     G = the Gamma function,
!     p = param(1), q = param(2),
!     min = param(3), max = param(4).
!     min and max can also be used for comparison with the actual
!     sample min and max of x, or boundary-layer min & max
!     Note:
!     pdf                           r       rootterm
!     lowest possible kurt          0       >0
!     beta                          >0      >0
!     gaussian, border beta/lepto   1/0     1/0
!     more leptokurtic than beta    <0      nan
!----------------------------------------------------------------------
!        use ec_nan

IMPLICIT NONE
INTEGER, intent (in) :: mxn,n
REAL, intent (in)    :: tol
LOGICAL, intent(in)  :: det
REAL, intent (inout) :: DATA(mxn)
INTEGER, intent (out):: flag
REAL, intent (out)   :: dev
REAL, intent (out)   :: param(4)
INTEGER  :: i,nv
DOUBLE PRECISION  :: sumx,sumy,sumx2,sumxy,d2sum,d3sum,d4sum
REAL  :: xq,yq,a,diff,skew,kurt
REAL  :: r, rootterm, helpparam(2), range
LOGICAL  :: ok(mxn)

CALL log_insane('qcbeta')
flag=0
!  create non-nan mask
where (.NOT.isnan(DATA))
ok=.true.
elsewhere
ok=.false.
endwhere
IF (count(ok) <= 5) THEN
CALL log_error( '[qcbeta] too many NAN data')
  flag=1
  dev=nan
  param=(/ nan, nan, nan, nan /)
  RETURN
END IF
!  linear regression of non-nan values to eliminate trend
sumx = 0.
sumy = 0.
sumxy = 0.
sumx2 = 0.
nv=0
DO i= 1,n
  IF (ok(i)) THEN
    sumx  = sumx + DBLE(i)
    sumy  = sumy + DBLE(DATA(i))
    sumxy = sumxy+ DBLE(i)*DBLE(DATA(i))
    sumx2 = sumx2+ DBLE(i)*DBLE(i)
    nv=nv+1
  END IF
END DO
xq = SNGL(sumx)/FLOAT(nv)
yq = SNGL(sumy)/FLOAT(nv)
a  = SNGL((sumxy-sumx*sumy/DBLE(nv))/(sumx2-sumx*sumx/DBLE(nv)))
! Detrending may be disabled since then param might be more meaningful
IF (.NOT.(det)) THEN
  a = 0.
END IF
!  calculate difference terms of higher moments
d2sum = 0.
d3sum = 0.
d4sum = 0.
DO i= 1,n
  IF (ok(i)) THEN
    diff  = DATA(i)- ( yq + (FLOAT(i)-xq)*a)
    d2sum = d2sum+DBLE(diff*diff)
    d3sum = d3sum+DBLE(diff*diff*diff)
    d4sum = d4sum+DBLE(diff*diff*diff*diff)
  END IF
END DO
! skewness, kurtosis
skew = (SNGL(d3sum)/FLOAT(nv))/(SQRT(SNGL(d2sum)/FLOAT(nv))**3)
kurt = (SNGL(d4sum)/FLOAT(nv))/((SNGL(d2sum)/FLOAT(nv))**2)
!        write(*,*) skew, kurt !!!
! test criteria
! if skew=0, dev indicates kurt deviation from Gaussian
! else dev indicates deviation from borderline beta - gamma
dev=kurt-(3.+1.5*skew)
param=(/ nan, nan, nan, nan /)
IF (dev>=0) THEN
! pdf more leptokurtic than a beta distribution
! (limiting case at skew=0: Gaussian)
  flag = 1
  r = nan
  rootterm = nan
  helpparam = (/ nan, nan /)
! even more leptokurtic than user-defined tolerance?
  IF (dev>tol) THEN
    flag = 2
    CALL log_debug('[qcbeta] too leptokurtic :'//rstr(dev))
  END IF
ELSE
! calculate parameters of beta distribution, if possible
  r = 6.*(kurt-skew**2-1.)/(6.+3.*skew**2-2.*kurt)
  rootterm = (r+2.)**2*skew**2+16.*(r+1.)
  rootterm = (r+2.)*SQRT(skew**2/rootterm)
  helpparam(1) = r/2.*(1.+rootterm)
  helpparam(2) = r/2.*(1.-rootterm)
  IF (skew>0) THEN
    param(1) = minval(helpparam)
    param(2) = maxval(helpparam)
  ELSE
    param(1) = maxval(helpparam)
    param(2) = minval(helpparam)
  END IF
  range=SQRT((param(1)+param(2)+1.)/(param(1)*param(2)))
  range=range*(SNGL(d2sum)/FLOAT(nv))*(param(1)+param(2))
  param(3) = yq-range*param(1)/(param(1)+param(2))
  param(4) = param(3)+range
  IF ((param(1) < 1.).AND.(param(2) < 1.)) THEN
! bimodal (U-shaped) beta distribution
! probably indicates jump in timeseries of data
    flag = 2
    CALL log_debug('[qcbeta] bimodal distribution :'// &
                   rstr(param(1))//' '//rstr(param(2)))
  ELSE IF ((param(1) < 1.).OR.(param(2) < 1.)) THEN
! J-shaped beta distribution:
! strongly non-gaussian but still may be ok
    flag = 1
  ELSE
! unimodal, similar-to-gaussian beta distribution
    flag = 0
  END IF
END IF

END SUBROUTINE

!----------------------------------------------------------------------

SUBROUTINE qcvarstat (DATA,mxn,n,l,varlim,varmax,flag)

!----------------------------------------------------------------------
!     Quality check:
!     Detect Discontinuities in varianceblablablablabbkbkjkljgjjlghl
!     in : DATA series        : real (mxn)
!          MXN array dim.     : int
!          Number of data     : int
!          L Haar window width: int
!          VARiance change LIM: real
!     out: VARiance MAX value : real
!          Instationarity FLAG: int
!----------------------------------------------------------------------
IMPLICIT NONE
INTEGER :: mxn,n,l
REAL :: DATA(mxn),varlim
INTEGER :: flag

INTEGER :: i,il,ir,j,ln,rn
REAL :: stdv
REAL :: varl,varr,varrat,varmax
DOUBLE PRECISION :: lx,lx2,rx,rx2
LOGICAL :: ok(mxn)

CALL log_insane('qcvarstat')
flag=0
varmax=0.
!  create non-nan mask
where (.NOT.isnan(DATA))
ok=.true.
elsewhere
ok=.false.
endwhere
IF (count(ok) <= 5) THEN
  CALL log_warning( '[qcvarstat]  too many NAN data')
  RETURN
END IF
! calculate mean and stdv and range
stdv = stdv_nan(DATA(1:n))
! initialize subwindow variance
i=l/2
il = 1
ir = l
lx  = 0.
lx2 = 0.
rx  = 0.
rx2 = 0.
rn=0
ln=0
DO j=il,i
  IF (ok(j)) THEN
    lx = lx + DBLE(DATA(j))
    lx2= lx2+ DBLE(DATA(j)*DATA(j))
    ln= ln+ 1
  END IF
END DO
DO j=i+1,ir
  IF (ok(j)) THEN
    rx = rx + DBLE(DATA(j))
    rx2= rx2+ DBLE(DATA(j)*DATA(j))
    rn= rn+ 1
  END IF
END DO
! loop data
DO i=1+l/2,n-l/2
  il = i-l/2+1
  ir = i+l/2
! do quick subwindow variances with nan removal
  IF (ok(il-1)) THEN
    lx = lx - DBLE(DATA(il-1))
    lx2= lx2- DBLE(DATA(il-1)*DATA(il-1))
    ln = ln - 1
  END IF
  IF (ok(i)) THEN
    lx = lx + DBLE(DATA(i))
    lx2= lx2+ DBLE(DATA(i)*DATA(i))
    ln = ln + 1
    rx = rx - DBLE(DATA(i))
    rx2= rx2- DBLE(DATA(i)*DATA(i))
    rn = rn - 1
  END IF
  IF (ok(ir)) THEN
    rx = rx + DBLE(DATA(ir))
    rx2= rx2+ DBLE(DATA(ir)*DATA(ir))
    rn = rn + 1
  END IF
  IF (ln > 2) THEN
    varl=REAL(lx2/DBLE(ln-1)-(lx**2)/(DBLE(ln)*DBLE(ln-1)))
  ELSE
    varl=nan
  END IF
  IF (rn > 2) THEN
    varr=REAL(rx2/DBLE(rn-1)-(rx**2)/(DBLE(rn)*DBLE(rn-1)))
  ELSE
    varr=nan
  END IF
!         print *,ln,rn,lx,lx2,rx,rx2
!      &         ,lx2/dble(ln-1)-(lx**2)/(dble(ln)*dble(ln-1))
!      &         ,rx2/dble(rn-1)-(rx**2)/(dble(rn)*dble(rn-1))
  IF (notnan(varl).AND.notnan(varr)) THEN
    varrat=ABS(varl-varr)/(stdv**2)
!           print *,mean,varl,varr,(stdv**2),varrat
    varmax=MAX(varmax,varrat)
  END IF
END DO
!  set flags if needed
IF (varmax > varlim) THEN
  flag = 2
  CALL log_debug('[qmvarstat] variance change '//rstr(varmax)//' > '//rstr(varlim))
ELSE
  flag=0
  CALL log_insane('[qcvarstat] max. variance change:'//rstr(varmax))
END IF

END SUBROUTINE

!----------------------------------------------------------------------

SUBROUTINE qcfturb (dat1,dat2,mxn,n,l,ftmin1,ftmin2,fturb,flag)

!----------------------------------------------------------------------
!     Stationarity Test after Forken & Wichura 1996:
!     in : DAT1 series (w)    : real (mxn)
!          DAT2 series (T,q,) : real (mxn)
!          MXN array dim.     : int
!          Number of data     : int
!          subwindow Length   : real
!          F_Turb min. soft fl: real
!          F_Turb min. hard fl: real
!     out: F_TURB             : real
!          qualtiy FLAG       : int
!----------------------------------------------------------------------

IMPLICIT NONE
INTEGER  :: mxn,n,l
REAL  :: dat1(mxn),dat2(mxn),ftmin1,ftmin2,fturb
INTEGER  :: flag

INTEGER  :: il(n),ir(n),nv(n) ,i,j,nsub,need,in
REAL  :: x(n),y(n),xy(n) ,covi(n),cova(n)  &
    ,covsum,cumsum,ft,flrat
LOGICAL  :: ok(n),free(n)

CALL log_insane('qcfturb')
! fraction of total flux used as threshold
flrat=0.90
! determine the subrecords
IF (l <= 0) THEN
  CALL log_warning( '[qcfturb]  subwindow too short')
  RETURN
END IF
nsub=n/l
IF (nsub <= 2) THEN
  CALL log_warning( '[qcfturb]  not enough data')
  RETURN
END IF
DO i=1,nsub
  il(i)=1+(i-1)*l
  ir(i)=i*l
END DO
! find the not-nan values
where (.NOT.isnan(dat1(1:n)).AND..NOT.isnan(dat2(1:n)))
ok=.true.
elsewhere
ok=.false.
endwhere
! caculate subrecord variances and their sum
x=0.
y=0.
xy=0.
nv=0
covi=0.
cova=0.
free=.false.
DO i=1,nsub
  DO j=il(i),ir(i)
    IF (ok(j)) THEN
      x(i) =x(i) +dat1(j)
      y(i) =y(i) +dat2(j)
      xy(i)=xy(i)+dat1(j)*dat2(j)
      nv(i)=nv(i)+1
    END IF
  END DO
  IF (nv(i) > 1) THEN
    covi(i)=1./REAL(nv(i)-1)*(xy(i)-(x(i)*y(i))/REAL(nv(i)))
  ELSE
    covi(i)=0.
  END IF
  cova(i)=ABS(covi(i))
  free(i)=.true.
END DO
covsum=sum(covi,free)
IF (covsum == 0) THEN
  CALL log_warning( '[qcfturb] not enough covariances')
  RETURN
END IF
! sum subrecord covariances, statring with the largest amounts
! and remember when 90% of full-record value are reached
need=1
cumsum=0
DO i=1,nsub
  in=maxloc(cova,1,free)
  in=i
  free(in)=.false.
  cumsum=cumsum+covi(in)
  IF (cumsum/covsum < flrat) THEN
    need=i
  END IF
!         print *,i,cumsum/covsum,need
END DO
ft=REAL(need)/REAL(nsub)
fturb=MIN(1.0,ft/flrat)
! flag if too large differnces
IF (fturb < ftmin1) THEN
  flag = 1
END IF
IF (fturb < ftmin2) THEN
  flag = 2
  CALL log_debug('[qcfturb] turbulence too intermittent :'//rstr(100.*fturb)//'%')
END IF
END SUBROUTINE

!----------------------------------------------------------------------

SUBROUTINE dolagcor (uwnd,vwnd,wwnd,posson,posdat,uyaw,xyaw  &
    ,mxn,n,l,dt,DATA,tshift)

!----------------------------------------------------------------------
!     Do lag correction:
!     find shift for maximum correlation and then
!     shift data to a lag that corresponds to the eddy-travel time
!     between anemometer and scalar sensor
!     in : U-WiND series      : real (mxn)
!          v-WiND series      : real (mxn)
!          W-WiND series      : real (mxn)
!          POSition SONic     : real (3)
!          POSition DATa sensr: real (3)
!          U-wind HeaDinG     : real
!          X-coord. HeaDinG   : real
!          MXN array dim.     : int
!          Number of data     : int
!          max. Lag (rec)     : int
!          Delta Time of data : real
!     i/o: scalar DATA        : real (mxn)
!     out: shIft for MAX.cor. : int
!          shIft for sepearat.: int
!----------------------------------------------------------------------

IMPLICIT NONE
INTEGER, intent(in)   :: mxn,n,l
REAL, intent(in)      :: uwnd(mxn),vwnd(mxn),wwnd(mxn)
REAL, intent(in)      :: posson(3),posdat(3),uyaw,xyaw,dt
REAL, intent(inout)   :: DATA(mxn)

REAL, PARAMETER      :: limit=0.10
INTEGER  :: i,j,imax,nn,ip,l1(2),l2(2),l3(2)
INTEGER  :: isep,shift
DOUBLE PRECISION  :: sumx,sumy,sumxy,sumx2,sumy2,cov,sigx,sigy
REAL  :: r,rmax,rnul,rquit
REAL  :: umean,vmean,ugeo,vgeo,phi
REAL  :: dx,dy,dxgeo,dygeo
REAL  :: sep,wsep,tsep,tshift

CALL log_insane('dolagcor')
rquit=0
rmax = 0
imax = 0
rnul=nan
l1=(/0,-1/)
l2=(/l,-l/)
l3=(/1,-1/)
! loop over all lags
pass: DO ip=1,2
!        print *,'ip',ip,l1(ip),l2(ip),l3(ip)
  DO i=l1(ip),l2(ip),l3(ip)
    sumx = 0.
    sumy = 0.
    sumx2= 0.
    sumy2= 0.
    sumxy= 0.
    nn=0
! compute each correlation
    DO j=l+1,n-l
      IF (notnan(DATA(j-i)).AND.notnan(wwnd(j))) THEN
        sumx  = sumx  +DBLE(DATA(j-i))
        sumx2 = sumx2 +DBLE(DATA(j-i)*DATA(j-i))
        sumy  = sumy  +DBLE(wwnd(j))
        sumy2 = sumy2 +DBLE(wwnd(j)*wwnd(j))
        sumxy = sumxy +DBLE(DATA(j-i)*wwnd(j))
        nn=nn+1
      END IF
    END DO
! compute correlations only if data are present
    IF (nn > 2) THEN
      cov  = (sumxy-sumx*sumy/DBLE(nn))/DBLE(nn)
      sigx = SQRT((sumx2-sumx*sumx/DBLE(nn))/DBLE(nn-1))
      sigy = SQRT((sumy2-sumy*sumy/DBLE(nn))/DBLE(nn-1))
      r = SNGL(cov/(sigx*sigy))
      IF (ABS(r) > rmax) THEN
        rmax = ABS(r)
        imax = i
      END IF
    ELSE
      r=nan
      imax=0
    END IF
!         print *,i,r,(r-rnul)/rnul,rmax
! remember zero-lag correlation only if data are present
    IF (i == 0) THEN
      IF (notnan(r)) THEN
        rnul = ABS(r)
        rquit=rnul*(1.-limit)
        CALL log_insane('[dolagcor] quit below'//rstr(rquit))
      ELSE
        rnul=nan
! quit subroutine if zero-lag correlation is nan
        RETURN
      END IF
    ELSE
! quit ip if lag correlation drops off
      IF (notnan(r).AND.ABS(r) < rquit) THEN
      CALL log_insane('[dolagcor] ip '//istr(ip)//' quit at'// &
                      istr(abs(i))//' of '//istr(l) )
        cycle pass
      END IF
    END IF
  END DO
END DO pass
CALL log_debug('[dolagcor] max response ratio: '//rstr((rmax-rnul)/rnul))
CALL log_debug('[dolagcor] corresponding shift: '//rstr(imax*dt)// &
               ' s or '//istr(imax)//' rec')
! compute expected lag due to wind
!     mean wind
umean=mean_nan(uwnd(1:n))
vmean=mean_nan(vwnd(1:n))
!     mean wind in geographic corrdinates
phi=uyaw+180.
ugeo=SIN(phi*deg2rad)*umean-COS(phi*deg2rad)*vmean
vgeo=COS(phi*deg2rad)*umean+SIN(phi*deg2rad)*vmean
!     sensor separation (anemometer to scalar)
dx=posdat(1)-posson(1)
dy=posdat(2)-posson(2)
!     sensor separation in geographic corrdinates
dxgeo=SIN(xyaw*deg2rad)*dx-COS(xyaw*deg2rad)*dy
dygeo=COS(xyaw*deg2rad)*dx+SIN(xyaw*deg2rad)*dy
!     sensor separation direction unity vector
sep=SQRT(dxgeo**2+dygeo**2)
dxgeo=dxgeo/sep
dygeo=dygeo/sep
!     scalar product is wind speed compunent along separation
wsep=-ugeo*dxgeo-vgeo*dygeo
tsep=sep/wsep
isep=nint(tsep/dt)
CALL log_debug('[dolagcor] mean wind: '//rstr(SQRT(ugeo**2+vgeo**2))// &
    ' m/s from '//istr(nint(MOD(180.+ATAN2(ugeo,vgeo)/deg2rad,360.)))//' deg')
CALL log_debug('[dolagcor] mean wind along separation: '//rstr(wsep)//' m/s')
CALL log_debug('[dolagcor] corresponding shift: '//rstr(tsep)//' s or '//istr(isep)//' rec')
! apply correction
!       shift=isep+imax
shift=imax-isep
CALL log_debug('[dolagcor] shift applied      : '//rstr(shift*dt)//' s or '//istr(shift)//' rec')
IF (shift > 0) THEN
  DATA(1+shift:n)=DATA(1:n-shift)
ELSE IF (shift < 0) THEN
  DATA(1:n+shift)=DATA(1-shift:n)
END IF
! output
tshift=dt*shift
END SUBROUTINE

!--c----------------------------------------------------------------------
END module ec_qcext
!**********************************************************************
