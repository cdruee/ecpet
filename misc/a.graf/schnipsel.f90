!!startnew
!! Alle neuen/geaenderten Zeilen sind mit !! eingerahmt
!! Alle Zeilen mit !! am Anfang kannst Du nach Durchsicht loeschen.
!! Kompilier-Probleme:
!! 1. Musste alle c durch ! ersetzen, nachdem ich Dateiendung auf f90
!! gesetzt hatte. Ohne f90 hatte gfortran Probleme mit 'use'.
!! 2. 'Function 'isnan' has no IMPLICIT type'
!! aber: Auskommentieren der function im Modul ec_nan führt zu neuer
!! Fehlermeldung 'rank/type mismatch'. Habe isnan so geändert dass
!! es ein Feld entgegennimmt & ausgibt (sieh separate Datei ec_nan.f90)
!! Unterschied zwischen mxn und n ist mir noch nicht ganz klar.

! ToDo (maybe): currently only valid for large N, as denominator
! is always N. For small N and the sample skewness and kurtosis
! correctly determined here will be biased estimators of
! population skewness and kurtosis
! (correction with N-1, N-2, N-3 required)
! But this makes only sense if equally implemented to all subroutines
! computing skewness and kurtosis. For typical N of turbulence data,
! it is irrelevant anyway.

! compile: gfortran -o schnipsel schnipsel.f90 ec_nan.o

!! dummy part to test inclusion into main program
       program qcbeta_test
        implicit none
        real,dimension(1:10)    :: data_
        integer                 :: flag_
        real                    :: dev_
        real,dimension(4)       :: param_
       
        data_=(/ 1., 2., 3., 2., 1.5, 4., 0.5, 2.5, 1.5, 1. /)
        call qcbeta(data_,10,10,1.,.FALSE.,flag_,dev_,param_)
        write(*,*) flag_
        write(*,*) dev_
        write(*,*) param_
       end program
!!end

!----------------------------------------------------------------------
!!startmod
       subroutine qcbeta (data,mxn,n,tol,det,flag,dev,param)
!!end
!----------------------------------------------------------------------
!     Check if higher moments are in range
!     in : DATA series        : real (mxn)
!          MXN array dim.     : int
!          Number of data     : int
!          !* hier koennen einstellbare parameter hin
!!startnew
!          tol       : real
!          det       : logical  
!!end
!     out: !* hier koennte ein oder mehrere qualitaesmasse hin
!!startnew
!          flag  : int
!          dev   : real
!          param : real(4)
!!end
!----------------------------------------------------------------------
!!startnew
       use ec_nan
!!end
       implicit none
       integer, intent (in) :: mxn,n
!!startnew
       real, intent (in)    :: tol
       logical, intent(in)  :: det
!!end
       real, intent (inout) :: data(mxn)
       integer, intent (out):: flag
!!startnew
       real, intent (out)   :: dev
       real, intent (out)   :: param(4)
!!end
       integer          :: i,nv
       double precision :: sumx,sumy,sumx2,sumxy,d2sum,d3sum,d4sum
       real             :: xq,yq,a,diff,skew,kurt
!!startmod
!! abweich wird schon durch out-parameter dev abgedeckt
!! stattdessen hier Hilfsvariablen fuer beta-Berechnung
       real             :: r, rootterm, helpparam(2), range
!!end
       logical          :: ok(mxn)

       print *,'qcbeta'
       flag=0
!  create non-nan mask
       where (.not.isnan(data))
         ok=.true.
       elsewhere
         ok=.false.
       endwhere
       if (count(ok).le.5) then
!         print *, 'ERROR: qchimom: too many NAN data'
         return
       endif
!  linear regression of non-nan values to eliminate trend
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
!!startnew
!! Detrending sollte abschaltbar sein da param dann ev. sinnvoller
!! diese Lösung ist nicht die eleganteste aber der kleinste Eingriff...
       if (.NOT.(det)) Then
        a = 0.
       endif
!!end
!  calculate difference terms of higher moments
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
! skewness, kurtosis
       skew = (sngl(d3sum)/float(nv))/(sqrt(sngl(d2sum)/float(nv))**3)
       kurt = (sngl(d4sum)/float(nv))/((sngl(d2sum)/float(nv))**2)
       write(*,*) skew, kurt !!!
! test criteria
!* hier kommt das Kriterium */
!       abweich=kurt-(3.+1.5*skew)
!       if ( abweich > 1. ) then
!         flag=2
!         print *,'qcbeta: skew/kurt ot of area'
!       endif
!!startnew
! if skew=0, dev indicates kurt deviation from Gaussian
! else dev indicates deviation from borderline beta - gamma
        dev=kurt-(3.+1.5*skew)
        if (dev>=0) then
! pdf more leptokurtic than a beta distribution
! (limiting case at skew=0: Gaussian)
         flag = 1
         r = nan
         rootterm = nan
         helpparam = (/ nan, nan /)
         param=(/ nan, nan, nan, nan /)
! even more leptokurtic than user-defined tolerance?    
         if (dev>tol) then
          flag = 2
         endif
        else
! calculate parameters of beta distribution, if possible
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
! bimodal (U-shaped) beta distribution
! probably indicates jump in timeseries of data
          flag = 2
         elseif ((param(1).LT.1.).OR.(param(2).LT.1.)) then
! J-shaped beta distribution:
! strongly non-gaussian but still may be ok
          flag = 1
         else
! unimodal, similar-to-gaussian beta distribution
          flag = 0
         endif
        endif
! param can be used to estimate the pdf of data:
! pdf(x)=G(p)*G(q)/G(p+q)*(x-min)**(p-1)*(max-x)**(q-1)
! where 
! G = the Gamma function,
! p = param(1), q = param(2),
! min = param(3), max = param(4).
! min and max can also be used for comparison with the actual
! sample min and max of x, or boundary-layer min & max
! Note:
! pdf				r	rootterm
! lowest possible kurt		0	>0
! beta				>0	>0
! gaussian, border beta/lepto	1/0	1/0
! more leptokurtic than beta	<0	nan
!!end
       end subroutine
