! c**********************************************************************
      program ec_post
c
c TODO List
c
c      comment declarations
c      post QC:
c        create flux flags
c        w nach planar fit > 0.125m/s, flag 1, Schwellwert suchen
c        ITC Foken & Wichura (1996)/Foken et al. (2004), Kl 0

      use ec_common
      use ec_nan
      use ec_datetime
      use ec_ecpack, rhoco2 => co2
      use miller

      implicit none

      integer, parameter :: mxrec=6*24*365
      integer, parameter :: mxp=5
c post tests definitions
      integer,parameter::
     &           mnw=1 ,itc=2 ,exs=3 ,fkm=4 ,fkl=5
      integer,parameter :: npts=5
      character(len=3),parameter::
     &  pts(npts)=(/'mnw','itc','exs','fkm','fkl'/)

      integer :: i,j,k
     &          ,flag(nval,ntst,mxrec)
     &          ,flag2(npts,mxrec)
     &          ,flag_C(mxrec)
     &          ,flag_H(mxrec)
     &          ,flag_E(mxrec)
     &          ,flgtime(2,3,mxrec)
     &          ,flxtime(2,3,mxrec)
     &          ,iarg
     &          ,idir(2)
     &          ,iostat
     &          ,it,iv
     &          ,inttime(2,3,mxrec)
     &          ,narg
     &          ,ni,nf,nd
     &          ,np
      real  ::   dd(mxrec)
     &          ,E0(mxrec)
     &          ,ff(mxrec)
     &          ,H0(mxrec)
     &          ,L_st(mxrec)
     &          ,pp(mxrec)
     &          ,q(mxrec)
     &          ,rho(mxrec)
     &          ,sig_T(mxrec)
     &          ,sig_v(mxrec)
     &          ,sig_w(mxrec)
     &          ,Tl(mxrec)
     &          ,Theta(mxrec)
     &          ,Theta_v(mxrec)
     &          ,u_st(mxrec)
     &          ,wmean(mxrec)
     &          ,xp(mxp),yp(mxp)
      real  ::   a_theta
     &          ,d_0
     &          ,in
     &          ,itcwm,itcwc
     &          ,itctm,itctc
     &          ,itclimit
     &          ,T_st
     &          ,valtmp(2)
     &          ,wlimit
     &          ,z_m

      logical ::disable(npts)
     &         ,terr

      character(len=22):: dati,datf,datstr
      character(len=32):: token
      character(len=256):: fmt
      character(len=512):: string
      character(len=512):: flgname,intname,flxname,filnam
      character(len=512):: opath,ppath
      character(len=2048):: line,outstr
c
c
c say hello
c
      write (*,*)
      write (*,*) 'EC_POST: EC-Pack postprocessing'
      write (*,*) '(c) 2011 '//
     &            'Clemens Druee, Umweltmeteorologie, Uni Trier'
      write (*,*)
c     look at the clock
      print *,'started at ',Ctime(int(time8()))
C
C BAUSTELLE
C
      print *,'BAUSTELLE'
      print *,'itclimit=0.3'
      itclimit=0.3
      print *,'wlimit=5.'
      wlimit=5.
      print *,'z_m=36.'
      z_m=12.
      print *,'d_0=24.'
      d_0=24.
      print *,'Polygon'
      np=5
      xp=(/10000.,10000.,-10000.,-10000.,10000./)
      yp=(/    0.,10000., 10000.,     0.,    0./)
      print *,'BAUSTELLE'
C
c
c default settings
c
      opath='tmp'
      ppath='ec-flux-conf'
      intname='inter-ec.dat'
      flgname='flags-ec.dat'
      flxname='ec-flux.dat'
      disable=.false.
c
c read stdin (ec-pack main config file syntax)
c
      iostat=0
      do while (iostat.eq.0)
c read line
        read (*,'(a)',iostat=iostat) line
        if (iostat.ne.0) exit
c strip comments
        if (index(line,'//').gt.1) then 
          line=line(1:index(line,'//')-1)
        else if (index(line,'//').eq.1) then 
          line=''
        endif
c ignore lines without assignments
        if (line.eq.''.or.index(line,'=').eq.0) cycle
!         print *,'>>'//trim(line)
c break up line and interpret data
        token=trim(line(1:index(line,'=')-1))
        string=trim(line(index(line,'=')+1:len_trim(line)))
        select case (token)
c paths
        case ('OutDir')
          opath=unquote(string)
          if (opath(len_trim(opath):len_trim(opath)).eq.'/') then
            opath=opath(1:len_trim(opath)-1)
          endif
          write (*,*) 'output path        :',trim(opath)
        case ('FluxName')
          flxname=unquote(string)
          write (*,*) 'ec-flux data file  :',trim(flxname)
        case ('Parmdir')
          ppath=unquote(string)
          if (ppath(len_trim(ppath):len_trim(ppath)).eq.'/') then
            ppath=ppath(1:len_trim(ppath)-1)
          endif
          write (*,*) 'param. path        :',trim(ppath)
        case ('InterName')
          intname=unquote(string)
          write (*,*) 'interval file      :',trim(intname)
c extensions
        case ('FlagsName')
          flgname=unquote(string)
          write (*,*) 'qc-flags file      :',trim(flgname)
        case ('QCdisable')
          do i=1,npts
            if (index(trim(string),pts(i)).gt.0) then
              disable(i)=.true.
              write (*,*) 'disabled post test '//pts(i)
            endif
          enddo
        end select
      enddo
c
c read command line arguments
c
      narg=iargc()
      if (narg.gt.0) then
        do iarg=1,narg
         call getarg(iarg,line)
         if (index(line,'-').eq.1) then
           if (index(line,'b').eq.2) call getarg(iarg+1,dati)
           if (index(line,'e').eq.2) call getarg(iarg+1,datf)
         endif
        enddo
      else
        write (*,*) 'usage: ec_post '//
     &              '[-b <begin processing timestamp>] '//
     &              '[-e <end processing timestamp>] '//
     &              ' < <ec-pack main config file>'
        write (*,*) 'command line arguments override settings in '//
     &              'ec-pack main config file'
        write (*,*) 'timestamp format: yyyy/mm/dd-hh:mm:ss.ss'
!         stop
      endif
c
c adjust paths
c
      if (len_trim(ppath).eq.0) ppath='.'
      if (len_trim(opath).eq.0) opath='.'
c
c read data
c
c interval file
c
      filnam=trim(ppath)//'/'//trim(intname)
      open(22,file=trim(filnam),status="old")
      read (22,'(a)',iostat=iostat) line
      if (index(line,'ncfile').ne.0.and.iostat.eq.0) then
        ni=0
        do while (iostat.eq.0)
          read (22,'(a)',iostat=iostat) line
          if (iostat.eq.0) then
            ni=ni+1
            read (line,
     &         '(2(i3.3,x,i2.2,x,i2.2,x)'//
     &         ',f10.8,x,f8.2,x,a,x,a)')
     &         (inttime(1,i,ni),i=1,3),
     &         (inttime(2,i,ni),i=1,3),
     &         (valtmp(i),i=1,2)
            pp(ni)=1000.*valtmp(2)  ! kPa -> Pa
          endif
        enddo
        write (*,*) 'read ',ni,' intervals from '//trim(filnam)
      else
        write (0,*) 'ERROR: interval file missing or corrupt'
     &              //':'//trim(filnam)
        stop
      endif
      close(22)
c
c flags file
c
      filnam=trim(ppath)//'/'//trim(flgname)
      open(23,file=trim(filnam),status="old")
      read (23,'(a)',iostat=iostat) line
      if (index(line,'ux__spk').ne.0.and.iostat.eq.0) then
        write (fmt,'(a,i3.3,a,i3.3,a)')
     &       '(2(i3.3,x,i2.2,x,i2.2,x),'
     &       ,nval*ntst,'(x,i1),'
     &       ,nval*nqm,'(x,g11.4))'
        iostat=0
        nf=0
        do while (iostat.eq.0)
          read (23,'(a)',iostat=iostat) line
          if (iostat.eq.0) then
            nf=nf+1
            read (line,trim(fmt))
     &       (flgtime(1,i,nf),i=1,3),
     &       (flgtime(2,i,nf),i=1,3),
     &       ((flag(iv,it,nf),iv=1,nval),it=1,ntst)
          endif
        enddo
        write (*,*) 'read ',nf,' flags from '//trim(filnam)
      else
        write (0,*) 'ERROR: flags file missing or corrupt'
     &              //':'//trim(filnam)
        stop
      endif
      close(23)
c
c flux data file
c
      filnam=trim(opath)//'/'//trim(flxname)
      open(24,file=trim(filnam),status="old")
      read (24,'(a)',iostat=iostat) line
      if (index(line,'EC_NCDF').eq.0) then
        write (0,*) 'ERROR: flux data file is corrupt'
        stop
      endif
      read (24,'(a)',iostat=iostat) line
c old format          dMeanW           #CO2
      if (index(line,'dMeanW           #CO2').ne.0
     &    .and.iostat.eq.0) then
        write (*,*) 'old flux data format recognized'
        nd=0
        read (24,*)
        do while (iostat.eq.0)
          fmt='(2(I3,1X,2(I2,1X)),9(I6,1X),2(I5,1X),'//
     &        '29(2(G15.5:,1X)),'//
     &        'I13,  1X,'//
     &        '7(2(G15.5:,1X)), 4(I15,1X), 12(G15.5:,1X))'
          read(24,'(a)',iostat=iostat) line
          if (iostat.eq.0) then
            nd=nd+1
            do while (index(line,'            NaN').gt.0)
              i=index(line,'            NaN')
              write (line(i:i+14),'(g15.5)') DUMMY
            enddo
            read(line,fmt)
     &       (flxtime(1,i,nd),i=1,3),
     &       (flxtime(2,i,nd),i=1,3),
     &       M,(Mok(i),i=1,7), Mok(TTime),
     &       (idir(i),i=1,2),
     &       Phys(QPVectWind), dPhys(QPVectWind),
     &       Mean(TSonic),dMean(TSonic),
     &       Mean(TCouple),dMean(TCouple),
     &       Mean(SpecHum),dMean(SpecHum),
     &       Std(Tsonic), dStd(TSonic),
     &       Std(Tcouple), dStd(Tcouple),
     &       Std(SpecHum), dStd(SpecHum),
     &       Std(U), dStd(U),
     &       Std(V), dStd(V),
     &       Std(W), dStd(W),
     &       Cov(TSonic,SpecHum),dCov(TSonic,SpecHum),
     &       Cov(TCouple,SpecHum),dCov(TCouple,SpecHum),
     &       Cov(TSonic,U),dCov(TSonic,U),
     &       Cov(TCouple,U),dCov(TCouple,U),
     &       Cov(SpecHum,U),dCov(SpecHum,U),
     &       Phys(QPHSonic),dPhys(QPHSonic),
     &       Phys(QPHTc),dPhys(QPHTc),
     &       Phys(QPLvE),dPhys(QPLvE),
     &       Phys(QPLvEWebb),dPhys(QPLvEWebb),
     &       Phys(QPSumLvE), dPhys(QPSumLvE),
     &       Phys(QPUstar),dPhys(QPUstar),
     &       Phys(QPTau),dPhys(QPTau),
     &       R,dR, Struct(TSonic,TSonic), dStruct(TSonic,TSonic),
     &       Struct(TCouple,TCouple), dStruct(TCouple,TCouple),
     &       Struct(SpecHum,SpecHum), dStruct(SpecHum,SpecHum),
     &       Struct(TSonic,SpecHum), dStruct(TSonic,SpecHum),
     &       Struct(TCouple,SpecHum), dStruct(TCouple,SpecHum),
     &       Phys(QPMeanW),dPhys(QPMeanW),
     &       Mok(rhoco2),
     &       Mean(rhoco2), dMean(rhoco2),
     &       Mean(specCO2), dMean(specCO2),
     &       Std(rhoco2), dStd(rhoco2),
     &       Std(specCO2), dStd(specCO2),
     &       Phys(QPFCO2),dPhys(QPFCO2),
     &       Phys(QPFCO2Webb),dPhys(QPFCO2Webb),
     &       Phys(QPSumFCO2), dPhys(QPSumFCO2),
     &       DiagFlag(QDDelta), DiagFlag(QDLock), 
     &       DiagFlag(QDHigh), DiagFlag(QDLow),
     &       (Mean(I), I=1,3),
     &       ((COV(I,J),I=1,3),J=1,3)
            Phys(QPDirFrom)=float(idir(1))
            dPhys(QPDirFrom)=float(idir(2))
c dereference variables
            dd(nd)=Phys(QPDirFrom)
            E0(nd)=Phys(QPSumLvE)
            ff(nd)=Mean(U)
            H0(nd)=Phys(QPHSonic)
            sig_T(nd)=Std(Tsonic)
            sig_v(nd)=Std(V)
            sig_w(nd)=Std(W)
            Tl(nd)=Mean(TSonic)
            q(nd)=Mean(SpecHum)
            u_st(nd)=Phys(QPUstar)
            wmean(nd)=Mean(W)
c derived variables
            Theta(nd)=Tl(nd)*(pnull/pp(nd))**(R_L/cp)
            rho(nd)=Phys(QPTau)/(Phys(QPUstar)**2)
            Theta_v(nd)=Theta(nd)*(1.+0.61*q(nd))
            a_theta=0.61*cp*Theta(nd)/L_v
            L_st(nd)=-(u_st(nd)**3*Theta_v(nd))/
     &               (kappa*g*(H0(nd)+a_theta*E0(nd))/(rho(nd)*cp))

          endif
        enddo
        write (*,*) 'read ',nf,' flux data from '//trim(filnam)
      else
        write (0,*) 'ERROR: flux data file missing or corrupt'
     &              //':'//trim(filnam)
        stop
      endif
      close(24)
c
c test if files are consistent
c
      terr=.false.
      do i=1,nd
        do j=1,3
          if (flxtime(1,j,i).ne.flgtime(1,j,i)) terr=.true.
        enddo
        if (terr) then
          write (0,'(a,x,i3,2(x,i2))')
     &      'ERROR: flux data and flag time inconsistent at:',
     &      (flxtime(1,j,i),j=1,3)
          print *,(flxtime(1,j,i),j=1,3),'=/=',(flgtime(1,j,i),j=1,3)
          stop
        endif
        do j=1,3
          if (flxtime(1,j,i).ne.inttime(1,j,i)) terr=.true.
        enddo
        if (terr) then
          write (0,'(a,x,i3,2(x,i2))')
     &      'ERROR: flux data and interval time inconsistent at:',
     &      (flxtime(1,j,i),j=1,3)
          print *,(flxtime(1,j,i),j=1,3),'=/=',(inttime(1,j,i),j=1,3)
          stop
        endif
      enddo
      write (*,*) 'file time consitency checked ok'
c
c Quality checks
c
      flag2=0
      do k=1,nd
          print *,'currently working on:',(flxtime(1,j,k),j=1,3)
c i. mean vertical wind
        if (.not.disable(mnw)) then
!           print *,(flxtime(1,j,k),j=1,3),abs(wmean(k))
          if (abs(wmean(k)).gt.wlimit) then
            print *,'mean w: limit exeeded at',(flxtime(1,j,k),j=1,3)
            flag2(mnw,k)=2
          endif
        endif
c ii. integr. turb. characteristics after Foken & Wichura
        if (.not.disable(itc)) then
         if (L_st(k).lt.0) then
          itcwm=sig_w(k)/u_st(k)
          T_st=H0(k)/(rho(k)*cp*u_st(k))
          itctm=sig_t(k)/T_st
          itcwc=itc_w((z_m-d_0)/L_st(k))
          itctc=itc_t((z_m-d_0)/L_st(k))
!           print *,sig_w(k),u_st(k),sig_t(k),T_st,L_st(k)
          if (abs(itctc-itctm).gt.itclimit*abs(itctm)) then
            print *,'ITC: t limit exeeded'
     &             ,itctm,itctc,abs(itctc-itctm)/abs(itctm)
            flag2(mnw,k)=2
          endif
          if (abs(itcwc-itcwm).gt.itclimit*abs(itcwm)) then
            print *,'ITC: w limit exeeded'
     &             ,itcwm,itcwc,abs(itcwc-itcwm)/abs(itcwm)
            flag2(mnw,k)=2
          endif
         endif
        endif
c iii. excluded sector wind direction
        if (.not.disable(itc)) then
        endif
c iv. footprint model after Kormann & Meixner
        if (.not.disable(fkm)) then
          call int_phi(xp,yp,np,100,dd(k)
     &                ,z_m,sig_v(k),ff(k),u_st(k),L_st(k),in)
        endif
c v. footprint model after Klun et al
        if (.not.disable(fkl)) then
        endif
      enddo

c     look at the clock
      print *,'finished at ',Ctime(int(time8()))


c----------------------------------------------------------------------
      contains
c----------------------------------------------------------------------


c----------------------------------------------------------------------
c Integral Turbulence Characteristics:   Universal Funtions
c
      real function itc_u(zeta)
c Foken & Wichura 1996, Table 4
      real , intent(in) :: zeta
      real :: res
      if (zeta.lt.-1.) then
        res=2.83*(-zeta)**(1./6.)
      elseif (zeta.lt.-0.0625) then
        res=2.83*(-zeta)**(1./8.)
      elseif  (zeta.lt.0.) then
        res=1.99
      else
        res=nan
      endif
      itc_u=res
      end function

!       real function itc_w(zeta)
! c Foken & Wichura 1996, Table 4
!       real , intent(in) :: zeta
!       real :: res
!       if (zeta.lt.-1.) then
!         res=2.00*(-zeta)**(1./6.)
!       elseif (zeta.lt.-0.0625) then
!         res=2.00*(-zeta)**(1./8.)
!       elseif (zeta.lt.0.) then
!         res=1.41
!       else
!         res=nan
!       endif
!       itc_w=res
!       end function

      real function itc_w(zeta)
c Foken (1991), after C Thomas (2001) Table1
      real , intent(in) :: zeta
      real :: res
      if (zeta.lt.-1.) then
        res=2.00*(-zeta)**(1./6.)
      elseif (zeta.lt.-0.0625) then
        res=2.00*(-zeta)**(1./8.)
      else
        res=1.41
      endif
      itc_w=res
      end function

!       real function itc_t(zeta)
! c Foken & Wichura 1996, Table 4
!       real , intent(in) :: zeta
!       real :: res
!       if (zeta.lt.-1.) then
!         res=1.00*(-zeta)**(-1./3.)
!       elseif (zeta.lt.-0.0625) then
!         res=1.00*(-zeta)**(-1./4.)
!       elseif (zeta.lt.0.) then
!         res=0.50*(-zeta)**(-1./2.)
!       else
!         res=nan
!       endif
!       itc_t=res
!       end function

      real function itc_t(zeta)
c Foken (1991), after C Thomas (2001) Table1
      real , intent(in) :: zeta
      real :: res
      if (zeta.lt.-1.) then
        res=1.00*(-zeta)**(-1./3.)
      elseif (zeta.lt.-0.0625) then
        res=1.00*(-zeta)**(-1./4.)
      else
        res=0.50*(-zeta)**(-1./2.)
      endif
      itc_t=res
      end function
! c----------------------------------------------------------------------
! c Stability Functions
! c
!       real function phi_h(zeta)
! c Businger 1971, recacultated by Hostrom, 1988
!       real , intent(in) :: zeta
!       real :: res
!       if (zeta.gt.0) then
!         res=0.95+7.8*zeta
!       else if (zeta.lt.0) then
!         res=0.95*(1.-11.6*zeta)**(-1./2.)
!       else 
!         res=1.
!       endif
!       phi_h=res
!       end function
! 
!       real function phi_m(zeta)
! c Businger 1971, recacultated by Hostrom, 1988
!       real , intent(in) :: zeta
!       real :: res
!       if (zeta.gt.0) then
!         res=1.+6.0*zeta
!       else if (zeta.lt.0) then
!         res=(1.-19.3*zeta)**(-1./4.)
!       else 
!         res=1.
!       endif
!       phi_m=res
!       end function
c----------------------------------------------------------------------
c Footprint integration
c
      subroutine int_phi(xp,yp,np,nd,dd,z,sigv,u,ust,Lst,in)
      implicit none
      real, intent(in)::xp(:),yp(:),dd
      integer,intent(in)::np,nd
      real, intent(in)::z,sigv,u,ust,Lst
      real, intent(out)::in
      real:: x,y,xr(np),yr(np),alpha,x0,y0,dx
      integer :: i,j,l,m,nx,ny
      double precision :: id,vd
      real, parameter :: pi=3.141593,deg2rad=3.141593/180.
c rotate polygon
      alpha=deg2rad*(-dd)
      do i=1,np
        xr(i)= cos(alpha)*yp(i)+sin(alpha)*xp(i)
        yr(i)=-sin(alpha)*yp(i)+cos(alpha)*xp(i)
!         print *,xr(i),yr(i),' rot'
      enddo
      dx=max((maxval(xr)-minval(xr)),(maxval(yr)-minval(yr)))
     &   /real(nd)
      x0=dx*floor(minval(xr)/dx)
      nx=ceiling((maxval(xr)-x0)/dx)
      y0=dx*floor(minval(yr)/dx)
      ny=ceiling((maxval(yr)-y0)/dx)
      id=0.D0
      do i=0,nx
        do j=0,ny
          x=x0+dx*float(i)
          y=y0+dx*float(j)
          call locpt (x,y,xr,yr,np,l,m)
          if (l.ge.0) then
!             print *,x,y,'1.',' mask'
            vd=phi_km(x,y,z,sigv,u,ust,Lst)*(dx**2)
            id=id+vd
!             print *,x,y,real(vd),' foot',real(id)
          else
!             print *,x,y,'O.',' foot',real(id)
!             print *,x,y,'O.',' mask'
          endif
        enddo
      enddo
      in=real(id)
      end subroutine int_phi
c
c----------------------------------------------------------------------
c Footprint Model by Korman & Meixner
c
      real function phi_km(x,y,z,sigv,u,ust,Lst)
      implicit none
      real, intent(in)::x,y,z,sigv,u,ust,Lst
      double precision :: phi_c,phi_m,kk,m,n,r,mu,ka,uu,xi,fxz,sigma,dy
      double precision, parameter :: pi=3.141593
      if (Lst.ge.0.) then
        phi_c=1.+5.0*(z/Lst)
        phi_m=1.+5.0*(z/Lst)
      else
        phi_c=(1.-16.0*(z/Lst))**(-1./2.)
        phi_m=(1.-16.0*(z/Lst))**(-1./4.)
      endif
!       print *,'phi_c,phi_m',phi_c,phi_m
      kk=kappa*ust*z/phi_c
      m=(ust*phi_m)/(kappa)
      if (Lst.ge.0.) then
        n=1./(1.+5.0*(z/Lst))
      else
        n=(1.-24.0*(z/Lst))/(1.-16.0*(z/Lst))
      endif
      r=2.+m-n
      mu=(1.+m)/r
      ka=kk/(z**n)
      uu=u/(z**m)
      xi=uu*(z**r)/((r**2)*ka)
      if (x.gt.0) then
        fxz=(1./sqrt(xi))*((xi**mu)/(x**(1+mu)))*exp(-xi/x)
        sigma=sigv*x/u
        dy=(1./(sqrt(2.*pi)*sigma))*exp(-(y**2)/(2.*(sigma**2)))
      else
        fxz=0.
        dy=0.
      endif
      phi_km=fxz*dy
      end function
c----------------------------------------------------------------------
      end program ec_post
