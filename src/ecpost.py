# -*- coding: utf-8 -*-
"""
Created on Sat May 26 18:47:48 2018

@author: clemens
"""

import logging
import numpy as np
import pandas as pd


import ecconfig
import ecutils as ec



# ----------------------------------------------------------------
#
def derived_variables(intervals):
  #! derived variables
  #      IF (notnan(tl(nd)).AND.notnan(pp(nd))) THEN
  #        theta(nd)=tl(nd)*(pnull/pp(nd))**(r_l/cp)
  #      ELSE
  #        theta(nd) = nan
  #      END IF
  tl=intervals['mean_{:s}'.format(whichtemp)]
  intervals['theta']=tl*(ec.pnull/intervals['s_pp'])**(ec.r_l/ec.cp)
  #!              write (*,*)"Theta(nd) = ",Theta(nd)
  #      IF (notnan(tau(nd)).AND. notnan(u_st(nd)).AND.u_st(nd) /= 0.) THEN
  #        rho(nd)=tau(nd)/(u_st(nd)**2)
  #      ELSE
  #        rho(nd) = nan
  #      END IF
# warum nicht so???
  intervals['rho']=intervals['s_pp']/(ec.r_l*tl)
  #!              write (*,*)"rho(nd) = ",rho(nd)
  #      IF (notnan(theta(nd)).AND.notnan(q(nd))) THEN
  #        theta_v(nd)=theta(nd)*(1.+0.61*q(nd))
  #      ELSE
  #        theta_v(nd) = nan
  #      END IF
  intervals['theta_v']=intervals['theta']*(1.+0.61*intervals['q'])
  #!              write (*,*)"Theta_v(nd) = ",Theta_v(nd)
  #      IF (notnan(theta(nd))) THEN
  #        a_theta=0.61*cp*theta(nd)/l_v
  #      ELSE
  #        a_theta = nan
  #      END IF
  intervals['a_theta']=0.61*ec.cp*intervals['theta']/ec.l_v
  #!              write (*,*)"a_theta = ",a_theta
  #      IF (notnan(u_st(nd)).AND. notnan(theta_v(nd)).AND.  &
  #            notnan(h0(nd)).AND. notnan(a_theta).AND.  &
  #            notnan(e0(nd)).AND. notnan(rho(nd))) THEN
  #!              write (*,*)"L_st feucht",Theta_v(nd),notnan(Theta_v(nd))
  #        l_st(nd)=-(u_st(nd)**3*theta_v(nd))/  &
  #            (kappa*g*(h0(nd)+a_theta*e0(nd))/(rho(nd)*cp))
                    
  #      ELSE IF (notnan(u_st(nd)).AND.&
  #        notnan(theta(nd)).AND. notnan(h0(nd)).AND.  &
  #            notnan(rho(nd))) THEN
  #! calculate Obukhov lenght for dry air if humidity measurement missing
  #        l_st(nd)=-(u_st(nd)**3*theta(nd))/  &
  #            ((kappa*g*(h0(nd)+0.07*0.))/(rho(nd)*cp))
  #!              write (*,*)"L_st trocken"
  #      ELSE
  #        l_st(nd) = nan
  #!              write (*,*)"L_st nix
  #      END IF
  #!              write (*,*)"L_st(nd) = ",L_st(nd)
  for i  in intervals.index:
    if ( np.isfinite(intervals.loc[i,'ust']) and
         np.isfinite(intervals.loc[i,'theta_v']) and
         np.isfinite(intervals.loc[i,'h0']) and
         np.isfinite(intervals.loc[i,'a_theta']) and
         np.isfinite(intervals.loc[i,'esum']) and
         np.isfinite(intervals.loc[i,'rho']) ):
      intervals.loc[i,'l_st'] = (
                       -(intervals['ust']**3*intervals['theta_v'])/  
                          (ec.kappa*ec.g*
                            (intervals['hson']+
                              intervals['a_theta']*intervals['esum'])/
                            (intervals['rho']*ec.cp)
                          )
                      )
    elif ( np.isfinite(intervals.loc[i,'ust']) and
         np.isfinite(intervals.loc[i,'theta']) and
         np.isfinite(intervals.loc[i,'h0']) and
         np.isfinite(intervals.loc[i,'rho']) ):
      # calculate Obukhov lenght for dry air if humidity measurement missing
      intervals.loc[i,'l_st'] = (
                       -(intervals['ust']**3*intervals['theta'])/  
                          (ec.kappa*ec.g*
                            (intervals['hson']+ 0.07 * 0.)/
                            (intervals['rho']*ec.cp)
                          )
                      )
    else:
      intervals.loc[i,'l_st'] = np.nan
  #! convert kg_m^-2_m^-1 to mumol_m^-2_s^-1
  #      IF (notnan(c0(nd))) THEN
  #        cn(nd)=1000000./0.044*c0(nd)
  #      ELSE
  #        cn(nd) = nan
  #      END IF
  #      IF (notnan(c0_err(nd))) THEN
  #        cn_err(nd)=(1000000./0.044)*c0_err(nd)
  #      END IF

  # convert kg_m^-2_m^-1 to mumol_m^-2_s^-1
  intervals['cn'] = 1000000./0.044*intervals['fco2sum']
  intervals['dcn'] = (1000000./0.044)*intervals['dfco2sum']

  #! convert kg_m^-3 to mumol/mol
  #      IF (notnan(cco2(nd)).AND. notnan(tl(nd)).AND.  &
  #            notnan(pp(nd))) THEN
  #!             M(co2)=44g/mol
  #!             n(co2)=rho(co2)/M(co2)
  #!             M(air)=28.96
  #!             R(air)=287.102
  #!             n(air)=rho(air)/M(air) = p/(RT*M) = p/T * 1/RM(air)
  #!             n(co2)/n(air)=[rho(co2)*T*R(air)*M(air)]/[M(co2)*p]
  #        molco2(nd)=(cco2(nd)*287.102*28.96*tl(nd))/(pp(nd)*44.01)
  #        molco2(nd)=molco2(nd)*1000000. ! mol/mol -> umol/mol
  #      ELSE
  #        molco2(nd) = nan
  #      END IF

  # convert kg_m^-3 to mol/mol
  intervals['molco2'] = (intervals['rhoco2']*287.102*28.96*tl)/(intervals['s_pp']*44.01)
  # mol/mol -> umol/mol
  intervals['molco2'] = intervals['molco2'] *1000000. 

  #      IF (notnan(cco2_err(nd)).AND. notnan(tl(nd)).AND.  &
  #            notnan(pp(nd))) THEN
  #        molco2_err(nd)=(cco2_err(nd)*287.102*28.96*tl(nd)) /(pp(nd)*44.01)
  #        molco2_err(nd)=molco2_err(nd)*1000000. ! mol/mol->umol/mol
  #      ELSE
  #        molco2_err(nd) = nan
  #      END IF

  # convert kg_m^-3 to mol/mol
  intervals['dmolco2']=(intervals['drhoco2']*287.102*28.96*tl) /(intervals['s_pp']*44.01)
  # mol/mol->umol/mol
  intervals['dmolco2']=intervals['dmolco2']*1000000. 


  return intervals

#
#! Quality checks
#
#flag2=0
#DO k=1,nd
#  WRITE (tmpstr,*)'post-processing:',(flxtime(1,j,k),j=1,3)
#  CALL log_info(tmpstr)
#! i. mean vertical wind
#  IF (.NOT.disable(mnw)) THEN
#!           write (*,*)(flxtime(1,j,k),j=1,3),abs(wmean(k))
#    qm2(qmmnw,k)=ABS(wmean(k))
#    IF (notnan(wmean(k))) THEN
#      IF (ABS(wmean(k)) > wlimit1) THEN
#        WRITE (tmpstr,*)'mean w: limit1 exeed at',(flxtime(1,j,k),j=1,3)
#        CALL log_verbose(tmpstr)
#        flag2(:,mnw,k)=1
#      END IF
#      IF (ABS(wmean(k)) > wlimit2) THEN
#        WRITE (tmpstr,*)'mean w: limit2 exeed at',(flxtime(1,j,k),j=1,3)
#        CALL log_verbose(tmpstr)
#        flag2(:,mnw,k)=2
#      END IF
#    ELSE
#      WRITE (tmpstr,*)'mean w: missing',(flxtime(1,j,k),j=1,3)
#      CALL log_warning(tmpstr)
#      flag2(:,mnw,k)=2
#    END IF
#  END IF
#! ii. integr. turb. characteristics after Foken & Wichura
#  IF (.NOT.disable(itc)) THEN
#    f=2.*omega*SIN(lat*deg2rad)
#    IF (notnan(h0(k)).AND. notnan(rho(k)).AND.rho(k) /= 0..AND.  &
#          notnan(u_st(k)).AND.u_st(k) /= 0.) THEN
#      t_st=h0(k)/(rho(k)*cp*u_st(k))
#    ELSE
#      t_st = nan
#    END IF
#    IF (notnan(e0(k)).AND. notnan(rho(k)).AND.rho(k) /= 0..AND.  &
#          notnan(u_st(k)).AND.u_st(k) /= 0.) THEN
#      q_st=e0(k)/(rho(k)*l_v*u_st(k))
#    ELSE
#      q_st = nan
#    END IF
#!           write (*,*)'qcitc',(z_m-d_0)/L_st(k),u_st(k),T_st,q_st
#    DO ival=1,6
#      itcm = nan
#      itcc = nan
#      IF (ival == ux) THEN
#!             test u
#        IF (notnan(sigma(ux,k)).AND.  &
#              notnan(u_st(k)).AND.u_st(k) /= 0..AND.  &
#              notnan(l_st(k)).AND.l_st(k) /= 0.) THEN
#          itcm=sigma(ux,k)/u_st(k)
#          itcc=itc_u((z_m-d_0)/l_st(k),u_st(k),f)
#        ELSE
#          itcm=nan
#          itcc=nan
#        END IF
#      ELSE IF (ival == uz) THEN
#!             test w
#        IF (notnan(sigma(uz,k)).AND.  &
#              notnan(u_st(k)).AND.u_st(k) /= 0..AND.  &
#              notnan(l_st(k)).AND.l_st(k) /= 0.) THEN
#          itcm=sigma(uz,k)/u_st(k)
#          itcc=itc_w((z_m-d_0)/l_st(k),u_st(k),f)
#        ELSE
#          itcm=nan
#          itcc=nan
#        END IF
#      ELSE IF (ival == h2o) THEN
#!             test q
#        IF (notnan(sigma(h2o,k)).AND. notnan(q_st).AND.q_st /= 0..AND.  &
#              notnan(l_st(k)).AND.l_st(k) /= 0.) THEN
#          itcm=ABS(sigma(h2o,k)/q_st)
#          itcc=itc_t((z_m-d_0)/l_st(k))
#        ELSE
#          itcm=nan
#          itcc=nan
#        END IF
#      ELSE IF (ival == ts) THEN
#!             test t
#        IF (notnan(sigma(ts,k)).AND. notnan(t_st).AND.t_st /= 0..AND.  &
#              notnan(l_st(k)).AND.l_st(k) /= 0.) THEN
#          IF (ABS(h0(k)) < itchmin) THEN
#!                dont appply test if  if |H0| > 10 W/m^2
#            itcm=1.
#            itcc=1.
#          ELSE
#            itcm=ABS(sigma(ts,k)/t_st)
#            itcc=itc_t((z_m-d_0)/l_st(k))
#          END IF
#        ELSE
#          itcm=nan
#          itcc=nan
#        END IF
#      ELSE
#!             no test for v and co2
#        itcm=1.
#        itcc=1.
#      END IF
#      IF (notnan((itcc)).AND. notnan(itcm).AND.itcm /= 0) THEN
#        ditc=ABS(itcc-itcm)/ABS(itcc)
#        IF (ditc/=ditc) THEN
#          WRITE (tmpstr,*) 'ITC unexplained nan in',val(ival)
#          CALL log_verbose(tmpstr)
#        END IF
#      ELSE
#        ditc = nan
#!              write(*,*)'!!   explained nan:',val(ival),itcm,itcc
#      END IF
#!            if (ival.eq.ux.or.ival.eq.uz) then
#!              write(*,*)'z_m',z_m,' d_0',d_0,' L_st(k)',L_st(k)
#!              write(*,*)'z/L',(z_m-d_0)/L_st(k),' u*',u_st(k),' f',f
#!            endif
#      IF (ival == 1) THEN
#        qm2(qmitu,k)=ditc
#      ELSE IF (ival == 3) THEN
#        qm2(qmitw,k)=ditc
#      ELSE IF (ival == 5) THEN
#        qm2(qmitq,k)=ditc
#      ELSE IF (ival == 6) THEN
#        qm2(qmitt,k)=ditc
#      END IF
#!             write (*,*)val(ival),sigma(ival,k),ditc
#      IF (ditc > itclim1) THEN
#        flag2(ival,itc,k)=1
#      END IF
#      IF (ditc > itclim2) THEN
#        WRITE (tmpstr,*)'ITC: limit exeeded ',val(ival),ditc
#        CALL log_verbose(tmpstr)
#        flag2(ival,itc,k)=2
#      ELSE IF (isnan(ditc)) THEN
#        WRITE (tmpstr,*)'ITC: undefined ',val(ival)
#        CALL log_verbose(tmpstr)
#        flag2(ival,itc,k)=1
#      END IF
#    END DO
#  END IF
#! iii. excluded sector wind direction
#  IF (.NOT.disable(exs)) THEN
#    IF (nex > 0) THEN
#      DO i=1,nex
#        IF (dd(k) > ex(1,i).AND.dd(k) < ex(2,i)) THEN
#          flag2(:,exs,k)=2
#          WRITE (tmpstr,*)'wind direction from excluded sector:' ,dd(k)
#          CALL log_verbose(tmpstr)
#        END IF
#      END DO
#    END IF
#  END IF
#! iv. footprint model after Kormann & Meixner
#!  IF (.NOT.disable(fkm)) THEN
#!    IF (notnan(dd(k)).AND. notnan(ff(k)).AND.ff(k) > 0..AND.  &
#!          notnan(sigma(uz,k)).AND.sigma(uz,k) > 0..AND.  &
#!          notnan(u_st(k)).AND.u_st(k) > 0..AND. notnan(l_st(k))) THEN
#!      CALL int_phi(nsrc,xp,yp,np,dd(k)  &
#!          ,z_m-d_0,sigma(uz,k),ff(k),u_st(k),l_st(k) ,in(:,k),xmax(k))
#!      qm2(qmfkf,k)=in(1,k)
#!      qm2(qmfkx,k)=xmax(k)
#!      IF (in(1,k) < minfoot) THEN
#!        WRITE (*,*)'footprint (K&M) off source #1 area' ,in(1,k)
#!        flag2(:,fkm,k)=2
#!!             else
#!!               write (*,*)'footprint (K&M) fraction:      '
#!!      &               ,in
#!      END IF
#!    ELSE
#!      qm2(qmfkf,k)=0.
#!      qm2(qmfkx,k)=0.
#!      WRITE (*,*)'footprint (K&M) indefinite'
#!      flag2(:,fkm,k)=2
#!    END IF
#!  END IF
#! iv. exessive error
#  IF (.NOT.disable(exe)) THEN
#    h0_errthr=SQRT(herrmin**2+(herrfac*h0(k))**2)
#    e0_errthr=SQRT(eerrmin**2+(eerrfac*e0(k))**2)
#    c0_errthr=SQRT(cerrmin**2+(cerrfac*c0(k))**2)
#    tauerrthr=SQRT(terrmin**2+(terrfac*(rho(k)*u_st(k)**2))**2)
#    tauerr=rho(k)*2.*u_st(k)*u_st_err(k)
#    IF (h0_err(k) > h0_errthr) THEN
#      WRITE (tmpstr,*)'exessive error in sensible heat flux:'  &
#          ,h0_err(k)/ABS(h0(k))*100.,'%'
#      CALL log_verbose(tmpstr)
#      flag2(ts,exe,k)=2
#    END IF
#    IF (e0_err(k) > e0_errthr) THEN
#      WRITE (tmpstr,*)'exessive error in   latent heat flux:'  &
#          ,e0_err(k)/ABS(e0(k))*100.,'%'
#      CALL log_verbose(tmpstr)
#      flag2(h2o,exe,k)=2
#    END IF
#    IF (c0_err(k) > c0_errthr) THEN
#      WRITE (tmpstr,*)'exessive error in           CO2 flux:'  &
#          ,c0_err(k)/ABS(c0(k))*100.,'%'
#      CALL log_verbose(tmpstr)
#      flag2(co2,exe,k)=2
#    END IF
#    IF (tauerr > tauerrthr) THEN
#      WRITE (tmpstr,*)'exessive error in      momentum flux:'  &
#          ,tauerr/(rho(k)*u_st(k)**2)*100.,'%'
#      CALL log_verbose(tmpstr)
#      flag2(ux:uy,exe,k)=2
#    END IF
#  END IF
#!call flush()
#END DO
#
#! Apply quality flags
#
#del=0
#fverb=1
#DO k=1,nd
#  WRITE (tmpstr,*)'applying flags:',(flxtime(1,j,k),j=1,3)
#  CALL log_info(tmpstr)
#  DO iflx=1,nflx
#    CALL log_verbose('... for flux:'//flx(iflx))
#! test flag dependences
#    tfn=0
#    DO iv=1,nval
#      DO it=1,ntst
#        tfn=tfn+1
#        tfnam(tfn)=val(iv)//'_'//tst(it)
#        tfval(tfn)=flag1(iv,it,k)
#      END DO
#      DO it=1,npts
#        tfn=tfn+1
#        tfnam(tfn)=val(iv)//'_'//pts(it)
#        tfval(tfn)=flag2(iv,it,k)
#      END DO
#    END DO
#    CALL fapply (tfn,tfnam,tfval,frules(iflx),flag(iflx,k))
#  END DO
#!       run fapply only once verbosely
#  IF (fverb > 0) fverb=0
#! flux flag interdependences
#  flagtmp=flag(:,k)
#  CALL flinter(nflx,flx,trim(irules),flagtmp,flag(:,k))
#! delete bad flux values
#  IF (flag(flt,k) >= kill) THEN
#    u_st(k) = nan
#    u_st_err(k) = nan
#    del(flt)=del(flt)+1
#  END IF
#  IF (flag(flh,k) >= kill) THEN
#    h0(k) = nan
#    h0_err(k) = nan
#    del(flh)=del(flh)+1
#  END IF
#  IF (flag(fle,k) >= kill) THEN
#    e0(k) = nan
#    e0_err(k) = nan
#    del(fle)=del(fle)+1
#  END IF
#  IF (flag(flc,k) >= kill) THEN
#    c0(k) = nan
#    c0_err(k) = nan
#    cn(k) = nan
#    cn_err(k) = nan
#    del(flc)=del(flc)+1
#  END IF
#END DO
#
#! wite flags to flags file
#
#OPEN(ff2fid,FILE=trim(opath)//'/'//trim(ff2name),STATUS="replace")
#IF (nsrc <= 1) THEN
#  srcstr =""
#ELSE
#  WRITE (srcstr,'(''SRC'',I2.2,999(X,''SRC'',I2.2))')(i,i=1,nsrc)
#END IF
#WRITE (ff2fid,'(999(x,a))') 'doy1 h1 m1 doy2 h2 m2',  &
#    ((val(iv)//'_'//pts(ipts),iv=1,nval),ipts=1,npts), (q2n(iq2),iq2=1,nq2),  &
#    trim(srcstr)
#IF (nsrc <= 1) THEN
#  WRITE (FMT,'(a,i3.3,a,i3.3,a,i3.3,a)') '(2(i3.3,x,i2.2,x,i2.2,x),'  &
#      ,nval*npts,'(x,i1),' ,nq2,'(x,g11.4))'
#ELSE
#  WRITE (FMT,'(a,i3.3,a,i3.3,a,i3.3,a)') '(2(i3.3,x,i2.2,x,i2.2,x),'  &
#      ,nval*npts,'(x,i1),' ,nq2,'(x,g11.4)'  &
#      ,nsrc,'(x,g11.4))'
#END IF
#DO k=1,nd
#  IF (nsrc <= 1) THEN
#    WRITE(ff2fid,FMT) (flxtime(1,i,k),i=1,3),  &
#        (flxtime(2,i,k),i=1,3), ((flag2(iv,ipts,k),iv=1,nval),ipts=1,npts),  &
#        (qm2(iq2,k),iq2=1,nq2)
#  ELSE
#    WRITE(ff2fid,FMT) (flxtime(1,i,k),i=1,3),  &
#        (flxtime(2,i,k),i=1,3), ((flag2(iv,ipts,k),iv=1,nval),ipts=1,npts),  &
#        (qm2(iq2,k),iq2=1,nq2), (in(i,k),i=1,nsrc)
#  END IF
#END DO
#CLOSE(ff2fid)
#
#! write output data
#
#IOSTAT=0
#filnam=trim(opath)//'/'//trim(outname)
#OPEN(outfid,FILE=trim(filnam),STATUS="replace")
#FMT='(2(I3,1X,2(I2,1X)),'// '4(3(G15.5:,1X)),'//  &
#    '13(2(G15.5:,1X)))'
#WRITE (outfid,'(a)') '# EC-FRAME version '//version//  &
#    'generated '//timestr(time8())
#WRITE (outfid,'(a)') 'DOY Hr Mn '//  &
#    'DOY Hr Mn     '// 'UStar_qc        dUStar_qc       '//  &
#    'UStar_flag      '// 'H_qc            dH_qc           '//  &
#    'H_flag          '// 'LvE_qc          dLvE_qc         '//  &
#    'LvE_flag        '// 'FCO2_qc         dFCO2           '//  &
#    'FCO2_flag       '// 'FmolCO2_qc      dFmolCO2        '//  &
#    'Dir             Mean(vectorU)   '// 'Thetason        Mean(q)         '//  &
#    'CO2Mixr         dCO2Mixr        '// 'rho             LStar           '//  &
#    'FPTarget        '// 'pres            '
#WRITE (outfid,'(a)') '-   -  -  '//  &
#    '-   -  -      '// '[m/s]           [m/s]           '//  &
#    '[index]         '// '[W/m^2]         [W/m^2]         '//  &
#    '[index]         '// '[W/m^2]         [W/m^2]         '//  &
#    '[index]         '// '[kg/m^2]        [kg/m^2]        '//  &
#    '[index]         '// '[umol/m^2]      [umol/m^2]      '//  &
#    '[deg]           [m/s]           '// '[K]             [kg/kg]         '//  &
#    '[umol/mol]      [umol/mol]      '// '[kg/m^3]        [m]             '//  &
#    '[percent]       '// '[hPa]           '
#DO k=1,nd
#  outval=(/ u_st(k),u_st_err(k),REAL(flag(flt,k)),  &
#           h0(k),h0_err(k),REAL(flag(flh,k)),  &
#           e0(k),e0_err(k),REAL(flag(fle,k)),  &
#           c0(k),c0_err(k),REAL(flag(flc,k)),  &
#           cn(k),cn_err(k),  &
#           dd(k),ff(k), theta(k),q(k),  &
#           molco2(k),molco2_err(k), rho(k),l_st(k),  &
#           in(1,k)*100., pp(k)/100.  &
#      /)
#  DO i=1,23
#    IF (isnan(outval(i))) outval(i)=dummy
#  END DO
#  WRITE(outfid,FMT) (flxtime(1,i,k),i=1,3),  &
#      (flxtime(2,i,k),i=1,3), outval(1:noutval)
#END DO
#CLOSE(outfid)
#!     statistics
#DO iflx=1,nflx
#  WRITE (tmpstr,*)'flux '//flx(iflx)//  &
#      ' eliminated:',100.*REAL(del(iflx))/REAL(nd),'%'
#  CALL log_info(tmpstr)
#END DO
#
#!     look at the clock
#CALL log_verbose('finished at '//ctime(INT(time8())))
#
#!----------------------------------------------------------------------
#contains
#!----------------------------------------------------------------------
#
#
#!----------------------------------------------------------------------
#! Integral Turbulence Characteristics:   Universal Funtions
#
#REAL FUNCTION itc_u(zeta,ust,f)
#! Combined Thomas (2001) & Foken (1997), as in TK3
#REAL, INTENT(IN) :: zeta,ust,f
#REAL :: res
#REAL :: zplus=1.0
#IF (zeta < -0.2) THEN
#  res=4.15*(-zeta)**(1./8.)
#ELSE IF (zeta < 0.4) THEN
#  res=0.44*LOG(zplus*f/ust)+6.3
#ELSE
#  res=2.7
#END IF
#itc_u=res
#END FUNCTION
#
#!       real function itc_u(zeta,ust,f)
#! c Thomas & Foken (2002)
#!       real , intent(in) zeta,ust,f
#!       real res
#!       real zplus=1.0
#!       if (zeta.lt.-3.0) then
#!         res=nan
#!       elseif (zeta.lt.-0.2) then
#!         res=4.15*(-zeta)**(1./8.)
#!       elseif (zeta.lt.0.4) then
#!         res=0.44*log(zplus*f/ust)+6.3
#!       else
#!         res=nan
#!       endif
#!       itc_u=res
#!       end function
#
#!       real function itc_u(zeta)
#! c Foken & Wichura (1996), refered to as Foken (1991) but
#! c NOT in Foken (1991)
#!       real , intent(in) zeta
#!       real res
#!       if (zeta.lt.-1.) then
#!         res=2.83*(-zeta)**(1./6.)
#!       elseif (zeta.lt.-0.0625) then
#!         res=2.83*(-zeta)**(1./8.)
#!       elseif  (zeta.lt.0.) then
#!         res=1.99
#!       else
#!         res=nan
#!       endif
#!       itc_u=res
#!       end function
#
#
#REAL FUNCTION itc_w(zeta,ust,f)
#! Combined Thomas (2001) & Foken (1997), as in TK3
#REAL, INTENT(IN) :: zeta,ust,f
#REAL :: res
#REAL :: zplus=1.0
#IF (zeta < -0.2) THEN
#  res=2.0*(-zeta)**(1./8.)
#ELSE IF (zeta < 0.4) THEN
#  res=0.21*LOG(zplus*f/ust)+3.1
#ELSE
#  res=1.3
#END IF
#itc_w=res
#END FUNCTION
#
#!       real function itc_w(zeta,ust,f)
#! c Thomas & Foken (2002)
#!       real , intent(in) zeta,ust,f
#!       real res
#!       real zplus=1.0
#!       if (zeta.lt.-3.0) then
#!         res=nan
#!       elseif (zeta.lt.-0.2) then
#!         res=1.30*(1.-2.*zeta)**(1./3.)
#!       elseif (zeta.lt.0.4) then
#!         res=0.21*log(zplus*f/ust)+3.1
#!       else
#!         res=nan
#!       endif
#!       itc_w=res
#!       end function
#
#!       real function itc_w(zeta)
#! c Foken (1991)
#! c Foken & Wichura (1996), Table 4
#!       real , intent(in) zeta
#!       real res
#!       if (zeta.lt.-1.) then
#!         res=2.00*(-zeta)**(1./6.)
#!       elseif (zeta.lt.-0.0625) then
#!         res=2.00*(-zeta)**(1./8.)
#!       elseif (zeta.lt.0.) then
#!         res=1.41
#!       else
#!         res=nan
#!       endif
#!       itc_w=res
#!       end function
#
#REAL FUNCTION itc_t(zeta)
#! Thomas & Foken (2002)
#! also as in TK3
#REAL, INTENT(IN) :: zeta
#REAL :: res
#IF (zeta < -1.) THEN
#  res=1.00*ABS(zeta)**(-1./3.)
#ELSE IF (zeta < -0.0625) THEN
#  res=1.00*ABS(zeta)**(-1./4.)
#ELSE IF (zeta < 0.02) THEN
#  res=0.50*ABS(zeta)**(-1./2.)
#ELSE
#  res=1.40*ABS(zeta)**(-1./4.)
#END IF
#itc_t=res
#END FUNCTION
#
#!       real function itc_t(zeta)
#! c Foken (1991)
#! c Foken & Wichura (1996) Table 4
#!       real , intent(in) zeta
#!       real res
#!       if (zeta.lt.-1.) then
#!         res=1.00*(-zeta)**(-1./3.)
#!       elseif (zeta.lt.-0.0625) then
#!         res=1.00*(-zeta)**(-1./4.)
#!       elseif (zeta.lt.0.) then
#!         res=0.50*(-zeta)**(-1./2.)
#!       endif
#!       itc_t=res
#!       end function
#! c----------------------------------------------------------------------
#! c Stability Functions
#! c
#!       real function phi_h(zeta)
#! c Businger 1971, recacultated by Hostrom, 1988
#!       real , intent(in) zeta
#!       real res
#!       if (zeta.gt.0) then
#!         res=0.95+7.8*zeta
#!       else if (zeta.lt.0) then
#!         res=0.95*(1.-11.6*zeta)**(-1./2.)
#!       else
#!         res=1.
#!       endif
#!       phi_h=res
#!       end function
#
#!       real function phi_m(zeta)
#! c Businger 1971, recacultated by Hostrom, 1988
#!       real , intent(in) zeta
#!       real res
#!       if (zeta.gt.0) then
#!         res=1.+6.0*zeta
#!       else if (zeta.lt.0) then
#!         res=(1.-19.3*zeta)**(-1./4.)
#!       else
#!         res=1.
#!       endif
#!       phi_m=res
#!       end function
#!----------------------------------------------------------------------
#SUBROUTINE postconfig(qccfile,path,prefix)
#
#! get config values for quality checks
#
#IMPLICIT NONE
#CHARACTER (LEN=*), INTENT(IN) :: qccfile,path,prefix
#
#CHARACTER (LEN=1024) :: istr,tmpstr
#CHARACTER (LEN=1024) :: iline,filename
#CHARACTER (LEN=32)   :: token
#INTEGER               :: i,IOSTAT,ival,iflx
#REAL                  :: value
#LOGICAL               :: FILE
#
#! first set defaults
#
#! inst. position
#!     set in main configutation file, if needed
#! i. mean vertical wind
#wlimit1=0.1
#wlimit2=0.15
#! ii. integr. turb. characteristics after Foken & Wichura
#itclim1=0.3
#itclim2=1.0
#itchmin=10.
#! iii. excluded sector wind direction
#!     no default
#! iv. footprint model after Kormann & Meixner
#!      z_m=36.
#!      d_0=24.
#minfoot=0.70
#! iv. exessive error
#herrmin=15.
#herrfac=0.3
#eerrmin=15.
#eerrfac=0.3
#cerrmin=6.5E-8
#cerrfac=0.3
#terrmin=0.05
#terrfac=0.12
#! flux-flag dependecies
#frutmp(flt)='ux__lim uy__lim uz__lim '// 'ux__srvh2 uy__srvh2 uz__srvh2 '//  &
#    'ux__fws uy__fws '// 'uz__mnwi1 uz__mnwh2 '//  &
#    'ux__exs '// 'ux__itc uz__itc'
#frutmp(flh)='ts__lim uz__lim '// 'ts__srvh2 uz__srvh2 '//  &
#    'ts__fws '// 'uz__mnwi1 uz__mnwh2 '//  &
#    'ux__exs '// 'uz__itc'
#frutmp(fle)='h2o_lim uz__lim '// 'h2o_srvh2 uz__srvh2 '//  &
#    'h2o_fws '// 'uz__mnwi1 uz__mnwh2 '//  &
#    'ux__exs '// 'uz__itc'
#frutmp(flc)='co2_lim uz__lim '// 'co2_srvh2 uz__srvh2 '//  &
#    'co2_fws '// 'uz__mnwi1 uz__mnwh2 '//  &
#    'ux__exs '// 'uz__itc'
#! flux-flag interdependecies
#irutmp='h_0ie_0 fc2ie_0'
#
#! then read configuartion file if present
#
#! decide to read separate file of command buffer
#IF (trim(qccfile) /= '-') THEN
#  FILE=.true.
#ELSE
#  FILE=.false.
#END IF
#!       write (*,*)'#',qccfile,'#',path,'#',prefix,'#',file
#! open file if needed
#IF (FILE) THEN
#  filename=trim(path)//'/'//trim(qccfile)
#  OPEN (qccfid,FILE=qccfile,STATUS='old',IOSTAT=IOSTAT)
#! if found use file else use defaults
#  IF (IOSTAT == 0) THEN
#    CALL log_verbose('using qc configuration file '//trim(qccfile))
#  ELSE
#    CALL log_critical('failed to open qc configuration file: '//trim(qccfile))
#    STOP
#  END IF
#ELSE
#  CALL log_verbose('reading qc configuration from command buffer')
#END IF
#! loop declarations
#IOSTAT=0
#iconf=1
#DO WHILE (IOSTAT == 0)
#  token=''
#  value=nan
#  IF (FILE) THEN
#! get one declaration from file
#    READ (qccfid,'(a)',IOSTAT=IOSTAT) iline
#! ignore comment lines and EOF
#    IF (IOSTAT == 0.AND.INDEX(iline,'#') /= 1) THEN
#! strip appended comments
#      IF (INDEX(iline,'#') > 1) THEN
#        iline=iline(1:INDEX(iline,'#')-1)
#      END IF
#!           strip leading blanks
#      DO WHILE (iline(1:1) == ' '.AND.len_trim(iline) > 1)
#        iline=iline(2:len_trim(iline))
#      END DO
#!           cut remaning string at first space
#      IF (len_trim(iline) > 0 .AND. INDEX(iline,' ') < len_trim(iline)) THEN
#!               write (*,*)trim(iline)
#        token=iline(1:(INDEX(iline,' ')-1))
#        istr=iline((INDEX(iline,' ')+1):len_trim(iline))
#        iotmp=0
#        READ(istr,*,IOSTAT=iotmp) value
#      ELSE
#        iotmp=2
#        token=trim(iline)
#      END IF
#    ELSE
#      iotmp=1
#      token=""
#    END IF
#  ELSE
#! get one declaration from command buffer
#    token=upcase(trim(conftok(iconf)))
#    istr=getconf(token,nconf,conftok,confstor)
#    READ(istr,*,IOSTAT=iotmp) value
#    IF (INDEX(token,trim(upcase(prefix))) /= 1) THEN
#      token=''
#      iotmp=1
#    ELSE
#      token=token(len_trim(prefix)+1:)
#    END IF
#  END IF
#  IF (iotmp /= 0) THEN
#    value=nan
#    ival=0
#  ELSE
#    ival=nint(value)
#  END IF
#! ignore others
#  IF (token == '') THEN
#! i. mean vertical wind
#  ELSE IF (trim(token) == upcase('wlimit1')) THEN
#    wlimit1=value
#  ELSE IF (trim(token) == upcase('wlimit2')) THEN
#    wlimit2=value
#! ii. integr. turb. characteristics after Foken & Wichura
#  ELSE IF (trim(token) == upcase('itclim1')) THEN
#    itclim1=value
#  ELSE IF (trim(token) == upcase('itclim2')) THEN
#    itclim2=value
#  ELSE IF (trim(token) == upcase('itchmin')) THEN
#    itchmin=value
#! iii. excluded sector wind direction
#!     set in main configutation file, if needed
#! iv. footprint model after Kormann & Meixner
#!      z_m=36.
#!      d_0=24.
#  ELSE IF (trim(token) == upcase('minfoot')) THEN
#    minfoot=value
#! iv. exessive error
#  ELSE IF (trim(token) == upcase('terrmin')) THEN
#    terrmin=value
#  ELSE IF (trim(token) == upcase('terrfac')) THEN
#    terrfac=value
#  ELSE IF (trim(token) == upcase('herrmin')) THEN
#    herrmin=value
#  ELSE IF (trim(token) == upcase('herrfac')) THEN
#    herrfac=value
#  ELSE IF (trim(token) == upcase('eerrmin')) THEN
#    eerrmin=value
#  ELSE IF (trim(token) == upcase('eerrfac')) THEN
#    eerrfac=value
#  ELSE IF (trim(token) == upcase('cerrmin')) THEN
#    cerrmin=value
#  ELSE IF (trim(token) == upcase('cerrfac')) THEN
#    cerrfac=value
#! flux-flag dependecies
#  ELSE IF (trim(token) == upcase('flagrule')) THEN
#    line=adjustl(unquote(istr))
#    iflx=-1
#    DO i=1,nflx
#!                 write (*,*),flx(i),index(trim(line),flx(i))
#      IF (INDEX(line,flx(i)) == 1) THEN
#        iflx=i
#      END IF
#    END DO
#    IF (iflx > 0) THEN
#      frutmp(iflx)=adjustl(line(4:))
#    ELSE
#      CALL log_error('no flux in flagrule:'//line)
#    END IF
#  ELSE IF (trim(token) == upcase('interrule')) THEN
#    irutmp=adjustl(unquote(istr))
#! flag kill value
#  ELSE IF (trim(token) == upcase('kill')) THEN
#    kill=nint(value)
#  ELSE
#    CALL log_verbose('WARNING: unkown config value: '//token)
#  END IF
#  iconf=iconf+1
#  IF (.NOT.FILE.AND.iconf > nconf) THEN
#    IOSTAT=-2
#  END IF
#END DO
#IF (FILE) THEN
#  CLOSE(qccfid)
#END IF
#WRITE (tmpstr,*) 'done reading qc configuration values:',iconf-1
#CALL log_verbose(tmpstr)
#
#! skip flux-flag dependecies if user settings are found
#DO iflx=1,nflx
#  IF (len_trim(frules(iflx)) == 0) THEN
#    CALL log_verbose('use flagrules from qc configuration for '//  &
#        flx(iflx))
#    frules(iflx)=frutmp(iflx)
#  ELSE
#    CALL log_verbose('use flagrules from command line for '//  &
#        flx(iflx))
#  END IF
#END DO
#IF (len_trim(irules) == 0) THEN
#  CALL log_verbose('use interrules from qc configuration')
#  irules=irutmp
#ELSE
#  CALL log_verbose('use interrules from command line')
#END IF
#CLOSE(29)
#END SUBROUTINE
#!----------------------------------------------------------------------
#SUBROUTINE fapply(nf,fnam,fval,rstr,outf)
#
#INTEGER, INTENT(IN) :: nf,fval(nf)
#INTEGER, INTENT(OUT) :: outf
#CHARACTER (LEN=7), INTENT(IN) :: fnam(nf)
#CHARACTER (LEN=*), INTENT(IN) :: rstr
#
#INTEGER               :: i,j,ll,thr
#CHARACTER (LEN=1)    :: action
#CHARACTER (LEN=1024) :: tmpstr
#CHARACTER (LEN=2048) :: str
#
#str=rstr ! dereference
#outf=0
#DO WHILE (len_trim(str) > 0)
#  str=adjustl(str)
#  CALL log_debug('#'//trim(str)//'#')
#  DO
#    IF (str(1:1) == " ".OR.len_trim(str) == 0) EXIT
#    i=-1
#    DO j=1,nf
#      IF (str(1:7) == fnam(j)) i=j
#    END DO
#    IF (i == -1) THEN
#      CALL log_critical('ERROR: unknown condition in flagrules')
#      STOP
#    ELSE
#    END IF
#    ll=INDEX(str," ")
#    IF (ll == 8) THEN
#      action='u'
#      thr=0
#    ELSE IF (ll == 10) THEN
#      action=str(8:8)
#      READ (str(9:9),'(i1)') thr
#    ELSE
#      action='q'
#      thr=0
#    END IF
#    WRITE (tmpstr,*)'fapply cond ',fnam(i),' action ',action ,' thr ',thr
#    CALL log_verbose(tmpstr)
#    select case (action)
#    case ('u')
#    outf=MAX(outf,fval(i))
#    IF (fval(i) > 0) THEN
#      WRITE (tmpstr,*)'... fapply uses      ',fnam(i),'=',fval(i)
#      CALL log_info(tmpstr)
#    END IF
#    case ('i')
#    IF (fval(i) >= thr) THEN
#      outf=MIN(2,outf+1)
#      WRITE (tmpstr,*)'... fapply increase  ',fnam(i),'=',fval(i)
#      CALL log_info(tmpstr)
#    END IF
#    case ('s')
#    IF (fval(i) >= thr) THEN
#      outf=1
#      WRITE (tmpstr,*)'... fapply soft flag ',fnam(i),'=',fval(i)
#      CALL log_info(tmpstr)
#    END IF
#    case ('h')
#    IF (fval(i) >= thr) THEN
#      outf=2
#      WRITE (tmpstr,*)'... fapply hard flag ',fnam(i),'=',fval(i)
#      CALL log_info(tmpstr)
#    END IF
#    case default
#    CALL log_critical('unknown action in fapply')
#    STOP
#  END select
#  str=adjustl(str(ll:))
#END DO
#END DO
#END SUBROUTINE


## ----------------------------------------------------------------
#
#  postprocessor main routine
#  
def postprocessor(conf,intervals):

  
  
  return intervals  

