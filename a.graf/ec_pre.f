C  ec_pre.f, (to become) part of ecpack (or its preprocessor)
C
C  ToDos marked with ???
C  
C  Copyright (C)
C    2011-    Clemens Druee, University of Trier, Germany
C    2011-    Alexander Graf, FZ Juelich, Germany (a.graf@fz-juelich.de)
C    Architecture, Variable names, Comments closely follow ec_math.f
C    (C Arjan van Dijk and Arnold Moene)
C 
C  This program is free software; you can redistribute it and/or
C  modify it under the terms of the GNU General Public License
C  as published by the Free Software Foundation; either version 2
C  of the License, or (at your option) any later version.
C 
C  This program is distributed in the hope that it will be useful,
C  but WITHOUT ANY WARRANTY; without even the implied warranty of
C  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
C  GNU General Public License for more details.
C 
C  You should have received a copy of the GNU General Public License
C  along with this program; if not, write to the Free Software
C  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA  02111-1307, USA.
C 


      SUBROUTINE EC_Pr_Spike(x,N,M,xflag,L,S,step,consec,Flag)
C     ****f* ec_pre.f/EC_Pr_Spike
C NAME
C     EC_Pr_Spike
C SYNOPSIS
C     CALL EC_Pr_Spike(x,N,M,L,S,step,consec,Flag)
C FUNCTION
C     Look for "Spikes" (Vickers and Mahrt, 1997, J Atmos Ocean Technol
C      14:512) and flag them.
C INPUTS
C     x      : [REAL*8(N,M)]
C              Array with ((calibrated)) samples.
C	       First index counts quantities; second counter
C	       counts samples. Only the first N quantities
C	       and the first M samples are used.
C     N      : [INTEGER]
C              number of quantities
C     M      : [INTEGER]
C              number of samples
C     xflag  : [LOGICAL(N)]
C	       TRUE for those quantities, that shall be checked
C              (e.g., T(u) T(v) ... F(Timestamp) F(Diagnostic))
C     L	     : [INTEGER]
C	       length of screening window (e.g., 10 records)
C     S	     : [REAL*8]
C	       allowed deviation in StDevs in the beginning
C                  (e.g., 3.5)
C     step   : [REAL*8]
C  	       increase of S with every further iteration
C              (e.g., 0.1)
C     consec : [INTEGER]
C	       number of consecutive first-guess Spikes that won't 
C              be treated as such (e.g., 4)
C     Flag   : [LOGICAL(N, M)]
C	       If flag(j,i) is true, then quantity j in sample
C              i is not ok already before the Spike test.
C
C OUTPUTS
C     Flag   : [LOGICAL(N, M)]
C	       If flag(j,i) is true, then quantity j in sample
C              i is a Spike or was flagged already before.
C AUTHOR
C     Alexander Graf
C HISTORY
C     $Name: not supported by cvs2svn $???auto???
C     $Id: ec_pre.f,v 1.1.1.1 2011-05-09 13:41:55 clemens Exp $???auto???
C USES
C     
C     ***
      IMPLICIT NONE
      
      INTEGER N,M,i,j,k,L,Mok,consec,allow, consecutive
      LOGICAL Flag(N,M),FlagS(M),FlagOld(M),newspikes,xflag(N)
      REAL*8 x(N,M),S,step,Sum,Sum2,Mean,Std
C
C ???Loop through quantities (looping through records first=outer
C may be faster, but requires more help variables - reconsider)
C
      DO j=1,N
      IF (xflag(j)) THEN
       newspikes=.TRUE.
       DO i=1,M
        FlagS(i)=.FALSE.
        FlagOld(i)=Flag(j,i)
       end do
C
C Iterations
C
       DO allow=0,20
	  IF (.NOT.(newspikes)) GOTO 10
	  newspikes=.FALSE.
	  Mok=0
	  Sum=0
	  Sum2=0
        Mean=0
C
C Loop through records
C
	  DO i=1,M
        IF (FlagS(i)) Flag(j,i)=.TRUE. 
C
C Drop 'old' record out of moving window
C
	  IF ( (i-L .GT. 0) .AND. (.NOT.Flag(j,i-L)) ) THEN
	   Mok=Mok-1
	   Sum=Sum-x(j,i-L)
	   Sum2=Sum2-x(j,i-L)**2
	  END IF
C
C Include new record into moving window
C
	  IF (.NOT.Flag(j,i)) THEN
	   Mok=Mok+1
	   Sum=Sum+x(j,i)
	   Sum2=Sum2+x(j,i)**2
	   Mean=Sum/DBLE(Mok)
	   Std=Sum2/DBLE(Mok)-Mean**2
	   Std=Std*DBLE(Mok)/DBLE(Mok-1)
	   Std=SQRT(Std)
	  END IF
C
C Check for spikes
C
	  IF (Mok.GT.2) THEN
	   DO k=0,Mok-1
	    IF ( (.NOT.(Flag(j,i-k))) .AND.
     &    (ABS(x(j,i-k)-Mean).GT.((S+DBLE(allow)*step)*Std)) ) THEN
	     FlagS(i-k)=.TRUE.
	     newspikes=.TRUE.
             Flag(j,i-k)=.TRUE.
	    END IF
	   END DO
	  END IF
C
C next record
C
	 END DO
C
C next iteration
C
       END DO
C
C undo for (>= consec) consecutive spikes and
C also write stdout # found spikes (???uncomment if unwanted)
C 1st column will be quantity number,
C 2nd # found spikes (including old flags)
C 3rd old flags that are no spikes (but will be kept flagged)
C 4th sum of both (total # flags per quantity)
C
 10   sum=0
      sum2=0
      consecutive=0  
      DO i=1,M
       If (Flag(j,i)) sum2=sum2+1
       IF (FlagS(i)) THEN
        sum=sum+1
        consecutive=consecutive+1
       ELSE
        If (consecutive.GE.consec) THEN
        write(*,*) consecutive, " consecutive spikes un-detected"
         DO k=1,consecutive
          FlagS(i-k) = .FALSE.
          sum=sum-1
          IF (.NOT.(FlagOld(i-k))) THEN
           Flag(j,i-k) = .FALSE.
           sum2=sum2-1
          END IF
         END DO
        END IF           
        consecutive=0
       END IF
      END DO
      write(*,*) j, sum, sum2-sum, sum2
C
C next quantity
C 
      END IF
      END DO
      RETURN
      END
		
C
C ######################################################################
C

      SUBROUTINE EC_Pr_cross(x,N,M,xref,xlag,minl,maxl,Flag,corr,lags)
C     ****f* ec_pre.f/EC_Pr_cross
C NAME
C     EC_Pr_cross
C SYNOPSIS
C     CALL EC_Pr_cross(x,N,M,xref,xlag,minl,maxl,Flag,corr,lags)
C FUNCTION
C     empirically determine optimal lag of gas analyzer data
C     with respect to sonic by maximizing covariance,
C     and shift these quantities accordingly
C INPUTS
C     x      : [REAL*8(N,M)]
C              Array with ((calibrated)) samples.
C	         First index counts quantities; second counter
C	         counts samples. Only the first N quantities
C	         and the first M samples are used.
C     N      : [INTEGER]
C              number of quantities
C     M      : [INTEGER]
C              number of samples
C     xref	 : [INTEGER]
C	         quantity used as reference (e.g. 4 = vertical wind)
C     xlag   : [LOGICAL(N)]
C	         TRUE for those quantities, that shall be lagged
C              (e.g., F(u) F(v) F(w) F(Ts) T(Tc) T(Hum) T(CO2)...)
C     minl   : [INTEGER]
C  	         where to start looking for maximum correlation
C              (e.g., -20 for Open Path system, 0 for closed path)
C     maxl   : [INTEGER]
C	         where to stop looking for maximum correlation
C              (e.g., 20 for Open Path system, 200 for closed path)
C     Flag   : [LOGICAL(N, M)]
C	         If flag(j,i) is true, then quantity j in sample
C              i is not ok and not used in determining the lag 
C     corr   : [LOGICAL]
C              modify x and Flag (TRUE) accordingly,
C              or leave as they are, just reporting lags (FALSE)
C
C OUTPUTS
C     x      : [REAL*8(N,M)]
C              Array with ((calibrated)) samples.
C	         Modified only if corr is TRUE
C     Flag   : [LOGICAL(N, M)]
C	         Modified only if corr is TRUE
C     lags   : [INTEGER(N)]
C              Vector reporting found lag for each quantity
C              that was marked TRUE in xlag
C
C AUTHOR
C     Alexander Graf
C HISTORY
C     $Name: not supported by cvs2svn $???auto???
C     $Id: ec_pre.f,v 1.1.1.1 2011-05-09 13:41:55 clemens Exp $???auto???
C USES
C     
C     ***
      IMPLICIT NONE
      
      INTEGER N,M,i,j,k,xref,minl,maxl,lags(N),start,stp,M_,Cok
      LOGICAL Flag(N,M),xlag(N),corr,FlagOld(M)
      REAL*8 x(N,M),cov(minl:maxl),maxcov,xOld(M),sumx,sumy,sumprod
C
C Loop through quantities
C
      start=1-minl
      stp=M-maxl
      M_=M-(maxl-minl)
      DO j=1,N
       lags(j)=0
C
C try all the different lags
C
       IF (xlag(j)) THEN
        DO k=minl,maxl    
         sumx=0
         sumy=0
         sumprod=0
         Cok=0
         DO i=start,stp
          IF ( (.NOT.Flag(xref,i)) .AND. (.NOT.Flag(j,i+k)) ) THEN
           sumx=sumx+x(xref,i)
           Cok=Cok+1
           sumy=sumy+x(j,i+k)
           sumprod=sumprod+x(xref,i)*x(j,i+k)
          END IF
         END DO
         IF (Cok.GT.1) THEN
          cov(k)= 1.D0/DBLE(Cok-1)*(sumprod-1.D0/DBLE(Cok)*sumx*sumy)
         ELSE
          cov(k) = 0.D0
         END IF
          cov(k)=abs(cov(k))
        END DO
        maxcov=0.D0
        DO k=minl,maxl
         IF (cov(k).GT.maxcov) THEN
          maxcov=cov(k)
          lags(j)=k
         END IF
        END DO
        write(*,*) j, lags(j)
C
C shift if wanted. Flag places where we have no data to shift to
C
        IF (corr) THEN
         Do i=1,M
          FlagOld(i)=Flag(j,i)
          xOld(i)=x(j,i)
         END DO
         DO i=1,M
          IF ( (i.GE.1-lags(j)) .AND. (i.LE.M+lags(j)) ) THEN
           Flag(j,i)=FlagOld(i+lags(j))
           x(j,i)=xOld(i+lags(j))
          ELSE
           Flag(j,i)=.TRUE.
          END IF
         END DO
        END IF
C
C next quantity
C 
       END IF
      END DO
      RETURN
      END
