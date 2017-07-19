c----------------------------------------------------------------------

      subroutine qcbeta (data,mxn,n,flag)

c----------------------------------------------------------------------
c     Check if higher moments are in range
c     in : DATA series        : real (mxn)
c          MXN array dim.     : int
c          Number of data     : int
c          !* hier koennen einstellbare parameter hin *!
c     out: !* hier koennte ein oder mehrere qualitaesmasse hin *!
c          DiscontinuityFLAG  : int
c----------------------------------------------------------------------
      implicit none
      integer, intent (in) :: mxn,n
      real, intent (inout) :: data(mxn)
      integer, intent (out):: flag

      integer          :: i,nv
      double precision :: sumx,sumy,sumx2,sumxy,d2sum,d3sum,d4sum
      real             :: xq,yq,a,diff,skew,kurt
      real             :: abweich
      logical          :: ok(mxn)

      print *,'qcbeta'
      flag=0
c  create non-nan mask
      where (.not.isnan(data))
        ok=.true.
      elsewhere
        ok=.false.
      endwhere
      if (count(ok).le.5) then
!         print *, 'ERROR: qchimom: too many NAN data'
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
c test criteria
!* hier kommt das Kriterium */
!       abweich=kurt-(3.+1.5*skew)
!       if ( abweich > 1. ) then
!         flag=2
!         print *,'qcbeta: skew/kurt ot of area'
!       endif
      end subroutine
