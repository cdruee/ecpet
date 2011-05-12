! c**********************************************************************
      program ec_post
c
c TODO List
c
c      comment declarations
c      post QC:
c done   w nach planar fit > 0.125m/s, flag 1, Schwellwert suchen
c done   ITC Foken & Wichura (1996)/Foken et al. (2004), Kl 0
c ntbd   Quantifizierung zufälliger Fehler
c done   Footprint: zB.: nach Kormann & Meixner (2001)
c done   Ko-Abhängigkeit der Fluss-Flags durch Korrekturen: tau > LE & H >
CO2
c
c        Quantifizierung systematischer Fehler  (Energiebilanz,abschnittsweise in Abhängigkeit von Ernte, Blattfall etc., mindestens monatlich), wir wollen vergleichen, ob Berechnung für alle oder nur für z/L<0, E-Bil-Ratio: S(Rn-G)/S(H+LE)=f unterschiedlich, danach f*LE, H, CO2 falls z/L<0, Ausgabe der Fehler in Einheiten der Flüsse
c        Spike-Detektion für Flüsse: Tag/Nacht getrennt, 14-tägige Fenster (13 Tage Überlappung), Outlyer-Test, BoxCox-Test, wie Tino Rau


      use ec_common
      use ec_nan
      use ec_datetime
      use ec_ecpack, rhoco2 => co2
      use ec_foot

      implicit none

      integer, parameter :: mxrec=6*24*365
      integer, parameter :: mxp=128
c post tests definitions
      integer,parameter ::
     &           flt=1, flh=2 ,fle=3 ,flc=4
      integer, parameter :: nflx=4
      character(len=3),parameter::
     &  flx(nflx)=(/'tau','h_0','e_0','fc2'/)
      integer,parameter::
     &           mnw=1 ,itc=2 ,exs=3 ,fkm=4 ,exe=5
      integer,parameter :: npts=5
      character(len=3),parameter::
     &  pts(npts)=(/'mnw','itc','exs','fkm','exe'/)
c quality measures definitions
      integer,parameter :: nq2=4
      integer,parameter::
     &           qmmnw=1,qmitt=2,qmitw=3,qmfkm=4
      character(len=5),parameter::
     &  q2n(nq2)=(/'qmmnw','qmitt','qmitw','qmfkm'/)

      integer :: i,j,k
     &          ,del(nflx)
     &          ,flag1(nval,ntst,mxrec)
     &          ,flag2(nflx,npts,mxrec)
     &          ,flag(nflx,mxrec)
     &          ,flgtime(2,3,mxrec)
     &          ,flxtime(2,3,mxrec)
     &          ,iarg
     &          ,idir(2)
     &          ,iflx,itst,ipts,iq2,ival
     &          ,iostat
     &          ,it,iv
     &          ,inttime(2,3,mxrec)
     &          ,kill
     &          ,narg
     &          ,nex
     &          ,ni,nf,nd
     &          ,np
      real  ::   dd(mxrec)
     &          ,ff(mxrec)
     &          ,H0(mxrec),H0_err(mxrec)
     &          ,E0(mxrec),E0_err(mxrec)
     &          ,C0(mxrec),C0_err(mxrec)
     &          ,Cn(mxrec),Cn_err(mxrec)
     &          ,u_st(mxrec),u_st_err(mxrec)
     &          ,molco2(mxrec),molco2_err(mxrec)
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
     &          ,wmean(mxrec)
     &          ,xmax(mxrec)
      real  ::   a_theta
     &          ,C0_errthr,Cerrmin,Cerrfac
     &          ,d_0
     &          ,E0_errthr,Eerrmin,Eerrfac
     &          ,ex(2,mxp)
     &          ,H0_errthr,Herrmin,Herrfac
     &          ,in
     &          ,itcwm,itcwc
     &          ,itctm,itctc
     &          ,itclimit
     &          ,minfoot
     &          ,qm2(npts,mxrec)
     &          ,T_st
     &          ,tauerr
     &          ,tauerrthr,terrmin,terrfac
     &          ,valtmp(2)
     &          ,wlimit
     &          ,z_m
     &          ,xp(mxp),yp(mxp)

      logical ::disable(npts)
     &         ,terr
     &         ,usetst(nflx,ntst)
     &         ,useval(nflx,nval)
     &         ,usepts(nflx,npts)

      character(len=22):: dati,datf,datstr
      character(len=32):: token
      character(len=256):: fmt
      character(len=512):: string
      character(len=512):: flgname,intname,flxname,polname
      character(len=512):: outname,fl2name,filnam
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
c
c default settings
c
      opath='tmp'
      ppath='ec-flux-conf'
      intname='inter-ec.dat'
      flgname='flags-ec.dat'
      fl2name='flags2-ec.dat'
      flxname='ec-flux.dat'
      outname='qced-flux.dat'
      polname='area.dat'
      disable=.false.
      nex=0
C
C BAUSTELLE
C
      print *,'BAUSTELLE'
      print *,'itclimit=0.3'
      itclimit=0.3
      print *,'wlimit=5.'
      wlimit=5.
      print *,'z_m=36.'
      z_m=36.
      print *,'d_0=24.'
      d_0=24.
      print *,'minfoot=0.75'
      minfoot=0.75
      print *,'excess error coefs'
      Herrmin=15.
      Herrfac=0.3
      Eerrmin=15.
      Eerrfac=0.3
      Cerrmin=6.5E-8
      Cerrfac=0.3
      terrmin=0.05
      terrfac=0.12
      print *,'flux-flag dependecies'
c     &           spk=1 ,res=2 ,drp=3 ,lim=4 ,mom=5 ,dis=6 ,nst=7 ,lag=8
c     &          ,chr=9 ,mad=10,fws=11,cot=12,bet=13,vst=14,srv=15
      usetst(flt,:)=(/.true.,.true.,.true.,.true.,
     &                 .true.,.true.,.true.,.true.,
     &                 .false.,.false.,.false.,.false.,
     &                 .false.,.false.,.false./)
      usetst(flh,:)=usetst(flt,:)
      usetst(fle,:)=usetst(flt,:)
      usetst(flc,:)=usetst(flt,:)
c     &           ux=1,uy=2,uz=3,co2=4,h2o=5,ts=6,pres=7,
      useval(flt,:)=(/.true.,.true.,.true.,
     &                .false.,.false.,.false.,.false./)
      useval(flh,:)=(/.true.,.true.,.true.,
     &               .false.,.false.,.true.,.false./)
      useval(fle,:)=(/.true.,.true.,.true.,
     &                .false.,.true.,.true.,.false./)
      useval(flc,:)=(/.true.,.true.,.true.,
     &                .true.,.true.,.true.,.false./)
c     &           mnw=1 ,itc=2 ,exs=3 ,fkm=4 ,exe=5
      usepts(flt,:)=(/.false.,.false.,.true.,.false.,.true./)
      usepts(flh,:)=usepts(flt,:)
      usepts(fle,:)=usepts(flt,:)
      usepts(flc,:)=usepts(flt,:)
      print *,'kill=2'
      kill=2
      print *,'disable(fkm)=.true.'
      disable(fkm)=.true.
      print *,'BAUSTELLE'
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
        case ('SourceArea')
          polname=unquote(string)
          write (*,*) 'source area polygon file  :',trim(polname)
        case ('ExcludeSector')
          line=unquote(string)
          nex=nex+1
          read(line,*) ex(1,nex),ex(2,nex)
          if (ex(1,nex).ge.ex(2,nex)) then
            write (0,*) 'ERROR: excluded sector start >= end value'
          endif
          write (*,*) 'excluded sector #',nex
     &               ,'(',ex(1,nex),'--',ex(2,nex),')'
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
            pp(ni)=valtmp(2)     ! in Pa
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
     &       ,nval*nq2,'(x,g11.4))'
        iostat=0
        nf=0
        do while (iostat.eq.0)
          read (23,'(a)',iostat=iostat) line
          if (iostat.eq.0) then
            nf=nf+1
            read (line,trim(fmt))
     &       (flgtime(1,i,nf),i=1,3),
     &       (flgtime(2,i,nf),i=1,3),
     &       ((flag1(iv,it,nf),iv=1,nval),it=1,ntst)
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
            ff(nd)=Mean(U)
            H0(nd)=Phys(QPHSonic)
            E0(nd)=Phys(QPSumLvE)
            C0(nd)=Phys(QPSumFCO2)
            H0_err(nd)=dPhys(QPHSonic)
            E0_err(nd)=dPhys(QPSumLvE)
            C0_err(nd)=dPhys(QPSumFCO2)
            u_st(nd)=Phys(QPUstar)
            u_st_err(nd)=dPhys(QPUstar)
            sig_T(nd)=Std(Tsonic)
            sig_v(nd)=Std(V)
            sig_w(nd)=Std(W)
            Tl(nd)=Mean(TSonic)
            q(nd)=Mean(SpecHum)
            wmean(nd)=Mean(W)
c derived variables
            Theta(nd)=Tl(nd)*(pnull/pp(nd))**(R_L/cp)
            rho(nd)=Phys(QPTau)/(Phys(QPUstar)**2)
            Theta_v(nd)=Theta(nd)*(1.+0.61*q(nd))
            a_theta=0.61*cp*Theta(nd)/L_v
            L_st(nd)=-(u_st(nd)**3*Theta_v(nd))/
     &               (kappa*g*(H0(nd)+a_theta*E0(nd))/(rho(nd)*cp))
c convert kg_m^-2_m^-1 to mumol_m^-2_s^-1
            Cn(nd)=1000000./0.044*C0(nd)
            Cn_err(nd)=(1000000./0.044)*C0_err(nd)
c convert kg_m^-3 to mumol/mol
            molco2(nd)=(Mean(rhoco2)/44.E9)*8.31*Tl(nd)/pp(nd)
            molco2_err(nd)=(dMean(rhoco2)/44.E9)*8.31*Tl(nd)/pp(nd)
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
c read source area
c
      if (.not.disable(fkm)) then
        np=0
        filnam=trim(ppath)//'/'//trim(polname)
        open(25,file=trim(filnam),status="old")
        iostat=0
        do while (iostat.eq.0)
          read (25,'(a)',iostat=iostat) line
c ignore comment lines and EOF
          if (iostat.eq.0.and.index(line,'#').ne.1) then
c strip appended comments
            if (index(line,'#').gt.1)
     &        line=line(1:index(line,'#')-1)
            read (line,*) xp(np+1),yp(np+1)
            np=np+1
            print *,'source polygon',np,xp(np),yp(np)
          endif
        enddo
        close(25)
      endif
c
c Quality checks
c
      flag2=0
      do k=1,nd
          print *,'currently working on:',(flxtime(1,j,k),j=1,3)
c i. mean vertical wind
        if (.not.disable(mnw)) then
!           print *,(flxtime(1,j,k),j=1,3),abs(wmean(k))
          qm2(qmmnw,k)=abs(wmean(k))
          if (abs(wmean(k)).gt.wlimit) then
            print *,'mean w: limit exeeded at',(flxtime(1,j,k),j=1,3)
            flag2(:,mnw,k)=2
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
          qm2(qmitt,k)=abs(itctc-itctm)/abs(itctm)
          if (abs(itctc-itctm).gt.itclimit*abs(itctm)) then
            print *,'ITC: t limit exeeded'
     &             ,itctm,itctc,abs(itctc-itctm)/abs(itctm)
            flag2(:,mnw,k)=2
          endif
          qm2(qmitw,k)=abs(itcwc-itcwm)/abs(itcwm)
          if (abs(itcwc-itcwm).gt.itclimit*abs(itcwm)) then
            print *,'ITC: w limit exeeded'
     &             ,itcwm,itcwc,abs(itcwc-itcwm)/abs(itcwm)
            flag2(:,mnw,k)=2
          endif
         endif
        endif
c iii. excluded sector wind direction
        if (.not.disable(exs)) then
          if (nex.gt.0) then
            do i=1,nex
              if (dd(k).gt.ex(1,i).and.dd(k).lt.ex(2,i)) then
                flag2(:,exs,k)=2
                print *,'wind direction from excluded sector:'
     &                 ,dd(k)
              endif
            enddo
          endif
        endif
c iv. footprint model after Kormann & Meixner
        if (.not.disable(fkm)) then
          call int_phi(xp,yp,np,dd(k)
     &                ,z_m-d_0,sig_v(k),ff(k),u_st(k),L_st(k)
     &                ,in,xmax(k))
          qm2(qmfkm,k)=in
          if (in.lt.minfoot) then
            print *,'footprint (K&M) off source area'
     &             ,in
            flag2(:,fkm,k)=2
!           else
!             print *,'footprint (K&M) fraction:      '
!      &             ,in
          endif
        endif
c iv. exessive error
        if (.not.disable(exe)) then
          H0_errthr=sqrt(Herrmin**2+(Herrfac*H0(k))**2)
          E0_errthr=sqrt(Eerrmin**2+(Eerrfac*E0(k))**2)
          C0_errthr=sqrt(Cerrmin**2+(Cerrfac*C0(k))**2)
          tauerrthr=sqrt(terrmin**2+(terrfac*(rho(k)*u_st(k)**2))**2)
          tauerr=rho(k)*2.*u_st(k)*u_st_err(k)
          if (H0_err(k).gt.H0_errthr) then
            print *,'exessive error in sensible heat flux:'
     &             ,H0_err(k)/abs(H0(k))*100.,'%'
            flag2(flh,exe,k)=2
          endif
          if (E0_err(k).gt.E0_errthr) then
            print *,'exessive error in   latent heat flux:'
     &             ,E0_err(k)/abs(E0(k))*100.,'%'
            flag2(fle,exe,k)=2
          endif
          if (C0_err(k).gt.C0_errthr) then
            print *,'exessive error in           CO2 flux:'
     &             ,C0_err(k)/abs(C0(k))*100.,'%'
            flag2(flc,exe,k)=2
          endif
          if (tauerr.gt.tauerrthr) then
            print *,'exessive error in      momentum flux:'
     &             ,tauerr/(rho(k)*u_st(k)**2)*100.,'%'
            flag2(flt,exe,k)=2
          endif
        endif
        call flush()
      enddo
c
c Apply quality flags
c
      del=0
      do k=1,nd
        do iflx=1,nflx
          flag(iflx,k)=0
          do itst=1,ntst
            do ival=1,nval
              if (usetst(iflx,itst).and.useval(iflx,ival)) then
                flag(iflx,k)=max(flag(iflx,k),flag1(ival,itst,k))
              endif
            enddo
          enddo
          do ipts=1,npts
              if (usepts(iflx,ipts)) then
                flag(iflx,k)=max(flag(iflx,k),flag2(iflx,ipts,k))
              endif
          enddo
        enddo
        if (flag(flt,k).ge.kill) then
          u_st(k)=DUMMY
          u_st_err(k)=DUMMY
          del(flt)=del(flt)+1
        endif
        if (flag(flh,k).ge.kill) then
          H0(k)=DUMMY
          H0_err(k)=DUMMY
          del(flh)=del(flh)+1
        endif
        if (flag(fle,k).ge.kill) then
          E0(k)=DUMMY
          E0_err(k)=DUMMY
          del(fle)=del(fle)+1
        endif
        if (flag(flc,k).ge.kill) then
          C0(k)=DUMMY
          C0_err(k)=DUMMY
          Cn(k)=DUMMY
          Cn_err(k)=DUMMY
          del(flc)=del(flc)+1
        endif
      enddo
c
c wite flags to flags file
c
      open(30,file=trim(ppath)//'/'//trim(fl2name),status="replace")
      write (30,'(999(x,a))') 'doy1 h1 m1 doy2 h2 m2',
     &      ((flx(iflx)//'_'//pts(ipts),iflx=1,nflx),ipts=1,npts),
     &      (q2n(iq2),iq2=1,nq2)
           write (fmt,'(a,i3.3,a,i3.3,a)')
     &       '(2(i3.3,x,i2.2,x,i2.2,x),'
     &       ,nflx*npts,'(x,i1),'
     &       ,nq2,'(x,g11.4))'
      do k=1,nd
        write(30,fmt)
     &       (flxtime(1,i,k),i=1,3),
     &       (flxtime(2,i,k),i=1,3),
     &       ((flag2(iflx,ipts,k),iflx=1,nflx),ipts=1,npts),
     &       (qm2(iq2,k),iq2=1,nq2)
      enddo
      close(30)
c
c wite output data
c
      iostat=0
      filnam=trim(opath)//'/'//trim(outname)
      open(31,file=trim(filnam),status="replace")
         fmt='(2(I3,1X,2(I2,1X)),'//
     &       '16(2(G15.5:,1X)))'
      write (31,'(a)')
     &  'DOY Hr Mn '//
     &  'DOY Hr Mn     '//
     &  'UStar_qc        dUStar_qc       '//
     &  'H_qc            dH_qc           '//
     &  'LvE_qc          dLvE_qc         '//
     &  'FCO2_qc         dFCO2           '//
     &  'FmolCO2_qc      dFmolCO2        '//
     &  'Dir             Mean(vectorU)   '//
     &  'Thetason        Mean(q)         '//
     &  'CO2Mixr         dCO2Mixr        '//
     &  'rho             LStar           '
      write (31,'(a)')
     &  '-   -  -  '//
     &  '-   -  -      '//
     &  '[m/s]           [m/s]           '//
     &  '[W/m^2]         [W/m^2]         '//
     &  '[W/m^2]         [W/m^2]         '//
     &  '[kg/m^2]        [kg/m^2]        '//
     &  '[umol/m^2]      [umol/m^2]      '//
     &  '[deg]           [m/s]           '//
     &  '[K]             [kg/kg]         '//
     &  '[umol/mol]      [umol/mol]      '//
     &  '[kg/m^3]        [m]             '
      do k=1,nd
        write(31,fmt)
     &       (flxtime(1,i,k),i=1,3),
     &       (flxtime(2,i,k),i=1,3),
     &       u_st(k),u_st_err(k),
     &       H0(k),H0_err(k),
     &       E0(k),E0_err(k),
     &       C0(k),C0_err(k),
     &       Cn(k),Cn_err(k),
     &       dd(k),ff(k),
     &       Theta(k),q(k),
     &       molco2(k),molco2_err(k),
     &       rho(k),L_st(k)
      enddo
      close(31)
c     statistics
      do iflx=1,nflx
        print *,'flux '//flx(iflx)//
     &          'eliminated:',100.*real(del(iflx))/real(nd),'%'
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
      elseif (zeta.lt.0.) then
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
      end program ec_post
