!**********************************************************************

! Code converted using TO_F90 by Alan Miller
! Date: 2016-03-22  Time: 17:19:04

module ec_qcvm
use ec_common
use ec_nan
!----------------------------------------------------------------------
!     Vickers and Mahrt quality checks

!     v01 15.02.2011 derived from turblib v11
!----------------------------------------------------------------------
contains

!----------------------------------------------------------------------

SUBROUTINE qcspike (values,mxn,n,l,limit,inc,cons,crit,f,frac,flag)

!----------------------------------------------------------------------
!     removes spikes from values series
!     in/out: values series               : real (mxn)
!     in: mxn array dim.                : int
!         Number of values                : int
!         calc stdev over mov L-windows : int
!         LIMIT for spikes (in stdevs)  : real
!         INCrement LIMIT per iteration : real
!         do not remove CONSecutive
!            values classified as spikes  : int
!         CRIT: flage more than .. spks :real
!         Fill (><0) or nan (=0)spikes  : int
!     out:FRACtion of spikes removed    : real
!         FLAG for left spikes          : int
!----------------------------------------------------------------------

IMPLICIT NONE
INTEGER, PARAMETER :: mxcons=16
INTEGER, INTENT(IN) :: mxn,n,l,cons,f
INTEGER, INTENT(OUT):: flag
REAL, INTENT(INOUT) :: values(mxn)
REAL, INTENT(IN)    :: limit,inc,crit
REAL, INTENT(OUT)   :: frac
INTEGER :: it,i,j,ii,nsum ,il,ir,concnt,nospike  &
    ,removed, spike(mxn)
REAL :: tresh,mean,stdv,trfac,vl,vr
DOUBLE PRECISION :: summ,sumq
LOGICAL :: rm(mxn)

CALL log_insane('qcspike')
rm=.false.
flag=0
removed=0
! reset flags
DO j=1,mxn
  spike(j)=0
END DO
! start iteration
nospike=mxn
it=1
DO WHILE (it <= 10.AND.nospike > 0) ! max. 10 Iterations
!        print *,'starting iteration #',it
  nospike = 0
  trfac = (limit+inc*FLOAT(it))
! cycle through values, initialize fast variance
  summ = 0.
  sumq = 0.
  nsum=0
  DO j=1,l
    IF (notnan(values(j))) THEN
      summ = summ + DBLE(values(j))
      sumq = sumq + DBLE(values(j)*values(j))
      nsum=nsum+1
    END IF
  END DO
  DO i=1,n
!          if (mod(i,1000).eq.0) print *,'iteration #'//rstr(it)//' point #',i
! define mowing window-borders
    il = i-l/2
    ir = il+l-1
    IF (il < 1) THEN
    ELSE IF (il == 1) THEN
      il = 1
      ir = l
    ELSE IF (ir > n) THEN
      il = n-l+1
      ir = n
    ELSE
      IF (notnan(values(il))) THEN
        summ = summ -DBLE(values(il-1))
        sumq = sumq -DBLE(values(il-1)*values(il-1))
        nsum=nsum-1
      END IF
      IF (notnan(values(il))) THEN
        summ = summ +DBLE(values(ir))
        sumq = sumq +DBLE(values(ir)*values(ir))
        nsum=nsum+1
      END IF
    END IF
! calculate stddev
    IF (nsum > 2) THEN
      stdv = SQRT(SNGL(sumq-summ*summ/DBLE(nsum))/FLOAT(nsum-1))
      mean = SNGL(summ)/FLOAT(nsum)
    ELSE
      stdv=nan
      mean=nan
    END IF
! flag value
    tresh = trfac*stdv  ! increase thresh. with iteration
    IF (notnan(mean).AND.notnan(values(i))) THEN
      IF (ABS(values(i)-mean) > tresh) THEN
!              print *,'spike detected at',i
        spike(i) = 1
      ELSE
        spike(i) = 0
      END IF
    ELSE
      spike(i) = 0
    END IF
  END DO
! count number of consecutive ouliers
  concnt = 0
  DO i=1,n
    IF (spike(i) > 0) THEN
      concnt = concnt+1
      spike((i-concnt+1):i)=concnt
    ELSE
      concnt=0
    END IF
  END DO
! loop values to look for oultiers
  i=1
  DO WHILE (i <= n)
    IF (spike(i) > 0) THEN
! remove short sequences of outliers as spikes
      IF(spike(i) < cons) THEN
        il=i-1
        ir=i+spike(i)
        IF (il >= 1) THEN
          vl=values(il)
        ELSE
          vl=nan
        END IF
        IF (ir <= n) THEN
          vr=values(ir)
        ELSE
          vr=nan
        END IF
        IF (notnan(vl).AND.notnan(vr)) THEN
          DO ii=il+1,ir-1
            IF (f /= 0) THEN ! interpolate spike
              values(ii)=vl+(vr-vl)*REAL(ii-il)/REAL(ir-il)
            ELSE            ! set nan spike
              values(ii)=nan
            END IF
          END DO
          rm(ii)=.true.
        ELSE
          DO ii=il+1,ir-1
            values(ii)=nan
            rm(ii)=.true.
          END DO
        END IF
      ELSE
! mark longer sequences of outliers as no-spike
        spike(i:(i+spike(i)-1))=0
      END IF
! advance values position
      i=i+spike(i)
    ELSE
      i=i+1
    END IF
  END DO
! count spikes left and removed
  nospike=0
  removed=0
  DO i=1,n
    IF (spike(i) > 0) nospike=nospike+1
    IF (rm(i)) removed=removed+1
  END DO
  it=it+1
END DO
frac=REAL(removed)/REAL(n)
CALL log_debug('iteration #'//istr(it)//' spikes removed:'//istr(removed))
IF (removed > INT(FLOAT(n)*crit)) THEN
  flag = 1
  CALL log_debug('[qcspike] numerous spikes :'//istr(nint(frac*100.))//'%')
END IF
IF (nospike > 0) THEN
  flag = 2
  CALL log_warning('[qcspike] not all spikes removed')
END IF
END SUBROUTINE

!----------------------------------------------------------------------

SUBROUTINE qcampres (DATA,mxn,n,wid,maxempty,fracempty,flag)

!----------------------------------------------------------------------
!     Qality-check:
!     Resolution of data sufficient for flux calculations
!     Drop outs in data
!     in : DATA series        : real (mxn)
!          MXN array dim.     : int
!          Number of data     : int
!          Window WIDth       : int
!          req MAX EMPTY bins : real
!     out: max FRAC EMPTY bins: real
!          qualtiy FLAG       : int
!----------------------------------------------------------------------

IMPLICIT NONE
INTEGER :: mxn,n,wid
REAL :: DATA(mxn)
INTEGER :: flag

INTEGER :: nbin,cons
PARAMETER (nbin=100,cons=50)
INTEGER :: i,j,bin(nbin),ib,empty,maxem
REAL :: stdv,mean,rmin,rmax,binwid
REAL :: maxempty,fracempty
LOGICAL :: ok(mxn)

CALL log_insane('qcampres')
flag=0
maxem = 0
!  create non-nan mask
where (.NOT.isnan(DATA))
ok=.true.
elsewhere
ok=.false.
endwhere
IF (n < wid) THEN
  CALL log_warning('[qcampres] not enough data')
  fracempty=1.
  flag=2
  RETURN
END IF
DO i=1,n-wid,wid/2
  IF (numnotnan(DATA(i:(i+wid-1))) > 2) THEN
! calculate bin range from mean and stdv and range of data
    stdv = stdv_nan(DATA(i:(i+wid-1)))
    mean = mean_nan(DATA(i:(i+wid-1)))
    rmin = minval(DATA(i:i+wid-1),ok(i:i+wid-1))
    rmax = maxval(DATA(i:i+wid-1),ok(i:i+wid-1))
    IF (rmax-rmin > 7.*stdv) THEN
      rmin = mean - 3.5*stdv
      rmax = mean + 3.5*stdv
    END IF
!         print *,mean,stdv,rmin,rmax
    binwid = (rmax-rmin)/FLOAT(nbin-1)
! empty the bins
    bin=0
! classify data
    DO j=i,i+wid-1
      IF (notnan(DATA(j))) THEN
        ib = INT((DATA(j)-rmin)/binwid)+1
        IF ((ib <= nbin).AND.(ib >= 1)) bin(ib) = bin(ib) + 1
      END IF
    END DO
! count empty bins
    empty = 0
    DO j = 1,nbin
      IF (bin(j) == 0) empty = empty +1
    END DO
    maxem = MAX(maxem,empty)
!         print *,i,empty
!         if (empty.gt.maxempty*nbin) print *,empty,rmin,rmax,mean,stdv
  END IF
END DO
!       if (rflag.eq..false.) print *,'max empty bins:'//rstr(maxem)//'/',nbin
! flag window as too low resolution if too many bins empty
fracempty=REAL(maxem)/REAL(nbin)
CALL log_insane('fracempty'//rstr(fracempty))
IF (fracempty > maxempty) THEN
  CALL log_debug('[qcampres] max empty bins: '//istr(nint(100.*fracempty))//'%')
  flag = 2
END IF
END SUBROUTINE

!----------------------------------------------------------------------

SUBROUTINE qcdropout (DATA,mxn,n,wid,con1,con2,mcon,flag)

!----------------------------------------------------------------------
!     Qality-check:
!     Resolution of data sufficient for flux calculations
!     Drop outs in data
!     in : DATA series        : real (mxn)
!          MXN array dim.     : int
!          Number of data     : int
!          window WIDth       : int
!          max CONSec vals    : int
!     out: Dropouts FLAG      : logical
!----------------------------------------------------------------------

IMPLICIT NONE
INTEGER :: mxn,n
REAL :: DATA(mxn)
INTEGER :: flag

INTEGER :: wid,nbin
PARAMETER (nbin=100)
INTEGER :: i,j,cb(wid),ib,lb,maxcon
REAL :: stdv,mean,rmin,rmax,binwid
REAL :: con1,con2,mcon
LOGICAL :: fail,ok(mxn)


CALL log_insane('qcresol')
flag=0
maxcon=0
fail=.false.
!  create non-nan mask
where (.NOT.isnan(DATA))
ok=.true.
elsewhere
ok=.false.
endwhere
IF (n < wid) THEN
  CALL log_warning('[qcdroput] not enough data')
  flag=2
  RETURN
END IF
DO i=1,n-wid,wid/2
!  jump over empty intervals
  IF (count(ok(i:i+wid-1)) <= 2) cycle
!  calculate stddev
  mean = mean_nan(DATA(i:i+wid-1))
  stdv = stdv_nan(DATA(i:i+wid-1))
  rmin = minval(DATA(i:i+wid-1),ok(i:i+wid-1))
  rmax = maxval(DATA(i:i+wid-1),ok(i:i+wid-1))
  IF (rmax-rmin > 7.*stdv) THEN
    rmin = mean - 3.5*stdv
    rmax = mean + 3.5*stdv
  END IF
  binwid = (rmax-rmin)/FLOAT(nbin-1)
!  caculate bin number and count cb up if bin number is unchanged
  lb=0
  DO j=1,wid
    ib = INT((DATA(i+j-1)-rmin)/binwid)+1
    IF (j == 1) THEN
      cb(j)=1
    ELSE IF (ib == lb) THEN
      cb(j)=cb(j-1)+1
    ELSE
      cb(j)=1
    END IF
    lb=ib
  END DO
!  flag window as too low resolution if too many bins empty
  IF (maxval(cb(10:90)) > INT(con1*REAL(wid))  &
        .OR.maxval(cb(90:100)) > INT(con2*REAL(wid))  &
        .OR.maxval(cb(1:10)) > INT(con2*REAL(wid))) THEN
    flag=2
    fail=.true.
  END IF
  maxcon=MAX(maxcon,maxval(cb(:)))
  mcon=REAL(maxcon)/REAL(wid)
END DO
IF (fail) CALL log_debug('[qcdropout] '//istr(maxcon)//' consecutive values')
END SUBROUTINE


!----------------------------------------------------------------------

SUBROUTINE qchimom (DATA,mxn,n,maxskew,minkurt,maxkurt ,skew,kurt,flag)

!----------------------------------------------------------------------
!     Quality check:
!     Detect strange higher moments in data
!     in : DATA series        : real (mxn)
!          MXN array dim.     : int
!          Number of data     : int
!          L Haar window width: int
!          Max SKEW           : int(2)
!          Min KURT           : int(2)
!          Max KURT           : int(2)
!     out: SKEWness           : real
!          KURTosis           : real
!          FLAG               : int
!----------------------------------------------------------------------

IMPLICIT NONE
INTEGER :: mxn,n
REAL :: DATA(mxn),maxskew(2),maxkurt(2),minkurt(2)
INTEGER :: flag

INTEGER :: i,nv
DOUBLE PRECISION :: sumx,sumy,sumx2,sumxy,d2sum,d3sum,d4sum
REAL :: xq,yq,a,diff,skew,kurt
LOGICAL :: ok(mxn)

flag=0
!  create non-nan mask
where (.NOT.isnan(DATA))
ok=.true.
elsewhere
ok=.false.
endwhere
IF (count(ok) <= 5) THEN
  CALL log_warning( '[qchimom] too many NAN data')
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
    sumx = sumx + DBLE(i)
    sumy = sumy + DBLE(DATA(i))
    sumxy =sumxy+ DBLE(i)*DBLE(DATA(i))
    sumx2 =sumx2+ DBLE(i)*DBLE(i)
    nv=nv+1
  END IF
END DO
xq = SNGL(sumx)/FLOAT(nv)
yq = SNGL(sumy)/FLOAT(nv)
a  = SNGL((sumxy-sumx*sumy/DBLE(nv))/(sumx2-sumx*sumx/DBLE(nv)))

!  calculate difference terms of higher moments
d2sum = 0.
d3sum = 0.
d4sum = 0.
DO i= 1,n
  IF (ok(i)) THEN
    diff = DATA(i)- ( yq + (FLOAT(i)-xq)*a)
    d2sum = d2sum+DBLE(diff*diff)
    d3sum = d3sum+DBLE(diff*diff*diff)
    d4sum = d4sum+DBLE(diff*diff*diff*diff)
  END IF
END DO
!      print *,d2sum,d3sum,d4sum

! flag skewness
skew = (SNGL(d3sum)/FLOAT(nv))/(SQRT(SNGL(d2sum)/FLOAT(nv))**3)
DO i=1,2
  IF (ABS(skew) > maxskew(i)) THEN
    flag = i
  END IF
END DO

! flag kurtosis
! odrinary definition of kurtosis
!    kurt = (sngl(d4sum)/float(n))/((sngl(d2sum)/float(n))**2) -3.
! vickert/mahrt use this (else 0 would be flagged!)
kurt = (SNGL(d4sum)/FLOAT(nv))/((SNGL(d2sum)/FLOAT(nv))**2)
DO i=1,2
  IF (kurt > maxkurt(i).OR.kurt < minkurt(i)) THEN
    flag = i
  END IF
END DO

IF (flag > 1) CALL log_debug('[qchimom] skew='//rstr(skew)//&
                             ', kurt='//rstr(kurt))
RETURN
END SUBROUTINE

!----------------------------------------------------------------------

SUBROUTINE qcdisco (DATA,mxn,n,l,hmax,varmax,flag)

!----------------------------------------------------------------------
!     Quality check:
!     Detect Discontinuities in data (using Haar transformation)
!     in : DATA series        : real (mxn)
!          MXN array dim.     : int
!          Number of data     : int
!          L Haar window width: int
!     out: Haar trans max val : real
!          DiscontinuityFLAG  : int
!----------------------------------------------------------------------
IMPLICIT NONE
INTEGER :: mxn,n,l
REAL :: DATA(mxn)
INTEGER :: flag

INTEGER :: i,il,ir,j,ln,rn
REAL :: mean,stdv,dmin,dmax,scale
REAL :: lm,rm,ht,hmax
REAL :: varl,varr,varrat,varmax
DOUBLE PRECISION :: lx,lx2,rx,rx2
LOGICAL :: ok(mxn)

CALL log_insane('qcdisco')
flag=0
hmax = 0.
varmax=0.
!  create non-nan mask
where (.NOT.isnan(DATA))
ok=.true.
elsewhere
ok=.false.
endwhere
IF (count(ok) <= 5) THEN
  CALL log_warning( '[qcdisco] too many NAN data')
  RETURN
END IF
! calculate mean and stdv and range
stdv = stdv_nan(DATA(1:n))
mean = mean_nan(DATA(1:n))
dmin = minval(DATA(1:n),ok(1:n))
dmax = maxval(DATA(1:n),ok(1:n))
! determine scale
scale = MIN(stdv,(dmax-dmin)/4.)
! intialize quick haar transform
i=l/2
il = 1
ir = l
rm = 0.
lm = 0.
rn=0
ln=0
DO j=il,i
  IF (ok(j)) THEN
    lm = lm + DATA(j)
    ln = ln + 1
  END IF
END DO
DO j=i+1,ir
  IF (ok(j)) THEN
    rm = rm + DATA(j)
    rn = rn + 1
  END IF
END DO
! intialize quick variance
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
! do quick haar transform with nan removal
  IF (ok(il-1)) THEN
    lm = lm - DATA(il-1)
    ln = ln - 1
  END IF
  IF (ok(i)) THEN
    lm = lm + DATA(i)
    ln = ln + 1
    rm = rm - DATA(i)
    rn = rn - 1
  END IF
  IF (ok(ir)) THEN
    rm = rm + DATA(ir)
    rn = rn + 1
  END IF
!  remember maximum tranform value
  IF (MIN(ln,rn) > 2) THEN
    ht = ABS(rm/REAL(rn)-lm/REAL(ln))/scale
    hmax = MAX(hmax,ABS(ht))
  END IF
!       print *,ht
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
! evaluate left/right variance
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
  IF (notnan(varl).AND.notnan(varr)) THEN
    varrat=ABS(varl-varr)/(stdv**2)
!           print *,mean,varl,varr,(stdv**2),varrat
    varmax=MAX(varmax,varrat)
  END IF
END DO
!  set flags if needed
IF (hmax > 3.) THEN
  flag = 2
  CALL log_debug('[qmdisco] Haar max. disontinuity '//rstr(hmax)//' > 3.')
ELSE IF (hmax > 2.) THEN
  flag = 1
ELSE
  flag=0
!        print *,'max. Haar value:',hmax
END IF
IF (varmax > 3.) THEN
  flag = 2
  CALL log_debug('[qmdisco] coherent variance change '//rstr(varmax)//' > 3.')
ELSE IF (varmax > 2.) THEN
  flag = 1
ELSE
  flag=0
!        print *,'max. variance change:',hmax
END IF

END SUBROUTINE

!----------------------------------------------------------------------

SUBROUTINE qcnonstat (ui,vi,hdi,mxn,n,minred,maxrn ,red,rnu,rnv,rns,flag)

!----------------------------------------------------------------------
!     Quality check:
!     Check stationarity of Wind
!     in : U Input            : real (mxn)
!          V Input            : real (mxn)
!          HeaDing of u Input : real (mxn)
!          MXN array dim.     : int
!          Number of data     : int
!          MIN REDuction      : real
!          MAX Rel iNcerase   : real
!     out: windspeed REDuction: real
!          Rel iNcerase u (||): real
!          Rel iNcerase v (|-): real
!          Rel iNceraSe vector: real
!          instationarity FLAG: int
!**********************************************************************

IMPLICIT NONE

INTEGER :: i,mxn,n,flag,nq
REAL :: minred,maxrn
REAL :: ui(mxn),vi(mxn),hdi(mxn),uo,vo,hdu
DOUBLE PRECISION :: sumx,sumy,sumxy,sumx2
REAL :: uq,red,rns,rnu,rnv,xq,yq,a,du,dv
REAL :: ugi,vgi,ugq,vgq,deg2rad,rho

CALL log_insane('qcnonstat')
flag=0
deg2rad = 3.14157/180.
!  calculate mean wind vector
ugq = 0.
vgq = 0.
nq=0
DO i=1,n
!  use only non-nan values
  IF (notnan(ui(i)).AND.notnan(vi(i))) THEN
!  turn wind to east/north(input wind: u along leg to u east, v north)
    ugi = ui(i)*SIN(deg2rad*hdi(i)) - vi(i)*COS(deg2rad*hdi(i))
    vgi = ui(i)*COS(deg2rad*hdi(i)) + vi(i)*SIN(deg2rad*hdi(i))
!  add to mean vector
    ugq = ugq + ugi
    vgq = vgq + vgi
    nq  =  nq + 1
  END IF
END DO
!  quit subroutine if no non-nan data
IF (nq <= 3) RETURN
!  mean wind vector (opposite to wind direction!) and direction
ugq=ugq/REAL(nq)
vgq=vgq/REAL(nq)
hdu = ATAN2(ugq,vgq)/deg2rad
!  average instantaneous wind
uq = 0.
DO i=1,n
  IF (notnan(ui(i)).AND.notnan(vi(i))) THEN
    uq = uq + SQRT(ui(i)*ui(i) +vi(i)*vi(i))/FLOAT(nq)
  END IF
END DO
red = SQRT(ugq*ugq+vgq*vgq) / uq
!       if (red.lt.minred) print *,'Speed reduction:',red

!  calculate alongwind relative nonstationarity
!  linear regression
sumx = 0.
sumy = 0.
sumxy = 0.
sumx2 = 0.
DO i= 1,n
  IF (notnan(ui(i)).AND.notnan(vi(i))) THEN
    rho = deg2rad*( 90. - hdu + hdi(i))
    uo = ui(i)*SIN(rho) - vi(i)*COS(rho)
    sumx = sumx + DBLE(i)
    sumy = sumy + DBLE(uo)
    sumxy =sumxy+ DBLE(i)*DBLE(uo)
    sumx2 =sumx2+ DBLE(i)*DBLE(i)
  END IF
END DO
xq = SNGL(sumx)/FLOAT(nq)
yq = SNGL(sumy)/FLOAT(nq)
a  = SNGL((sumxy-sumx*sumy/DBLE(nq))/(sumx2-sumx*sumx/DBLE(nq)))
!       print *,xq,yq,a
du = FLOAT(nq)*a
rnu = du / uq
!       if (rnu.gt.maxrn) print *,'alongwind relative nonstationarity:',rnu

!  calculate crosswind relative nonstationarity
!  linear regression
sumy = 0.
sumxy = 0.
DO i= 1,n
  IF (notnan(ui(i)).AND.notnan(vi(i))) THEN
    rho = deg2rad*( 90. - hdu + hdi(i))
    vo = ui(i)*COS(rho) + vi(i)*SIN(rho)
    sumy = sumy + DBLE(vo)
    sumxy =sumxy+ DBLE(i)*DBLE(vo)
  END IF
END DO
yq = SNGL(sumy)/FLOAT(nq)
a  = SNGL((sumxy-sumx*sumy/DBLE(nq))/(sumx2-sumx*sumx/DBLE(nq)))
!      print *,xq,yq,a
dv = FLOAT(nq)*a
rnv = dv / uq
!       if (rnv.gt.maxrn) print *,'crosswind relative nonstationarity:',rnv

!  vector wind relative nonstationarity
rns = SQRT(du*du +dv*dv)/uq
!       if (rns.gt.maxrn) print *,'vector wind relative instationarity:',rns

!  set flag when needed
IF (    (red < minred) .OR.(rnu > maxrn)  &
      .OR.(rnv > maxrn) .OR.(rns > maxrn)) THEN
  flag=1
!         print *,'[qcnonstat] too insationary: red=',red
!      &         ,' ,rn_max=',max(rnu,rnv,rns)
END IF

END SUBROUTINE

!----------------------------------------------------------------------

SUBROUTINE qclagcor (DATA,wwnd,mxn,n,l,lcor,flag)

!----------------------------------------------------------------------
!     Quality check:
!     Check if hidden laag between w-WInd and data
!     in : DATA series        : real (mxn)
!          W-WiDN series      : real (mxn)
!          HeaDing of u Input : real (mxn)
!          MXN array dim.     : int
!          Number of data     : int
!     out: opt shift rec(imax): int
!          hidden lag FLAG    : int
!----------------------------------------------------------------------

IMPLICIT NONE
INTEGER :: mxn,n,l
REAL :: DATA(mxn),wwnd(mxn)
INTEGER :: flag
REAL, PARAMETER:: limit=0.10
INTEGER :: i,j,imax,nn,ip,l1(2),l2(2),l3(2)
DOUBLE PRECISION :: sumx,sumy,sumxy,sumx2,sumy2,cov,sigx,sigy
REAL :: r,rmax,rnul,lcor,rquit

CALL log_insane('qclagcr')
flag=0
rmax = 0.
rquit= 0.
imax = 0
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
    END IF
!         print *,i,r,(r-rnul)/rnul,rmax
! remember zero-lag correlation only if data are present
    IF (i == 0) THEN
      IF (notnan(r)) THEN
        rnul = ABS(r)
        rquit=rnul*(1.-limit)
!             print *,'quit below',rquit
      ELSE
        rnul=nan
! quit subroutine if zero-lag correlation is nan
        RETURN
      END IF
    END IF
! quit ip if lag correlation drops off
    IF (i /= 0.AND.notnan(r)) THEN
      IF (ABS(r) < rquit) THEN
!             print *,'ip '//rstr(ip)//' quit at'//rstr(abs(i))//' of ',l
        cycle pass
      END IF
    END IF
  END DO
END DO pass
CALL log_insane('max response ratio: '//rstr((rmax-rnul)/rnul))
! compute index and flag
IF (notnan(rnul).AND.notnan(rmax)) THEN
  lcor = (rmax-rnul)/rnul
  IF (lcor > 0.10) THEN
    flag = 2
    CALL log_debug('[qclagcor] response ratio too large:'//rstr(lcor))
    CALL log_debug('[qclagcor] best correlation at '//istr(imax)// &
                   'records shift :'//rstr(rmax))
  ELSE
    CALL log_insane('[qclagcor] response ratio OK')
    CALL log_insane('[qclagcor] best correlation at '//istr(imax)// &
                   'records shift :'//rstr(rmax))
  END IF
END IF

END SUBROUTINE

!----------------------------------------------------------------------

SUBROUTINE qclimit (u,v,w,t,q,ppm,mxn,n  &
    ,limu,limw,limtl,limth,limql,limqh,limcl,limch ,flags)

!----------------------------------------------------------------------
!     Quality check:
!     Check if hidden lag between detrended w-WInd and detrended data
!     in : U-wind series      : real (mxn)
!          V-wind series      : real (mxn)
!          W-wind series      : real (mxn)
!          Temp.  series      : real (mxn)
!          Q spec. hum. series: real (mxn)
!          HeaDing of u Input : real (mxn)
!          MXN array dim.     : int
!          Number of data     : int
!          out of range FLAG  : logical
!----------------------------------------------------------------------

  IMPLICIT NONE
  INTEGER, INTENT(IN) :: mxn,n
  REAL, INTENT(IN)    :: u(mxn),v(mxn),w(mxn),t(mxn),q(mxn),ppm(mxn)
  REAL, INTENT(IN)     :: limu,limw,limtl,limth,limql,limqh,limcl,limch
  INTEGER, INTENT(OUT) :: flags(6)
  INTEGER               :: i
  REAL                 :: uh
  LOGICAL :: fail

  CALL log_insane('qclimit')
  flags=0
  fail=.FALSE.
  DO i=1,n
    IF(notnan(u(i)).AND.notnan(v(i))) THEN
      uh = SQRT(u(i)*u(i)+v(i)*v(i))
      IF (uh > limu.AND..NOT.fail) THEN
        fail = .true.
        flags(1)=2
        flags(2)=2
        CALL log_debug('[qclimit] uh > '//rstr(limu)//' m/s :'//rstr(uh))
      END IF
    END IF
  END DO
  fail=.FALSE.
  DO i=1,n
    IF(notnan(w(i))) THEN
      IF (ABS(w(i)) > limw.AND..NOT.fail) THEN
        fail = .true.
        flags(3)=2
        CALL log_debug('[qclimit] |w| > '//rstr(limw)//' m/s :'//rstr(w(i)))
      END IF
    END IF
  END DO
  fail=.FALSE.
  DO i=1,n
    IF(notnan(t(i))) THEN
      IF (((t(i) > limth).OR.(t(i) < limtl)).AND..NOT.fail) THEN
        fail = .true.
        flags(4)=2
        CALL log_debug('[qclimit] '//rstr(limtl)//' .. t .. '//rstr(limth)//' C:'//rstr(t(i)))
      END IF
    END IF
  END DO
  fail=.FALSE.
  DO i=1,n
    IF(notnan(q(i))) THEN
      IF (((q(i) > limqh).OR.(q(i) < limql)).AND..NOT.fail) THEN
        fail = .true.
        flags(5)=2
        CALL log_debug('[qclimit] '//rstr(limql)//' .. q .. '//rstr(limqh)//' g/kg:'//rstr(q(i)))
      END IF
    END IF
  END DO
  fail=.FALSE.
  DO i=1,n
    IF(notnan(ppm(i))) THEN
      IF (((ppm(i) > limch).OR.(ppm(i) < limcl)).AND..NOT.fail)THEN
        fail = .true.
        flags(6)=2
        CALL log_debug('[qclimit] '//rstr(limcl)//' .. ppm(co2) .. '//rstr(limch )//' umol/mol:'//rstr(ppm(i)))
      END IF
    END IF
  END DO

END SUBROUTINE


!----------------------------------------------------------------------
END module ec_qcvm
!**********************************************************************
