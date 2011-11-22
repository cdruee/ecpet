c**********************************************************************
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

! moved to ec_common
! c post tests definitions
!       integer,parameter ::
!      &           flt=1, flh=2 ,fle=3 ,flc=4
!       integer, parameter :: nflx=4
!       character(len=3),parameter::
!      &  flx(nflx)=(/'tau','h_0','e_0','fc2'/)
!       integer,parameter::
!      &           mnw=1 ,itc=2 ,exs=3 ,fkm=4 ,exe=5
!       integer,parameter :: npts=5
!       character(len=3),parameter::
!      &  pts(npts)=(/'mnw','itc','exs','fkm','exe'/)
! c quality measures definitions
!       integer,parameter :: nq2=5
!       integer,parameter::
!      &           qmmnw=1,qmitt=2,qmitw=3,qmfkf=4,qmfkx=5
!       character(len=5),parameter::
!      &  q2n(nq2)=(/'qmmnw','qmitt','qmitw','qmfkf','qmfkx'/)

      integer :: i,j,k
     &          ,del(nflx)
     &          ,flag1(nval,ntst,mxrec)
     &          ,flag2(nval,npts,mxrec)
     &          ,flag(nflx,mxrec)
     &          ,flgtime(2,3,mxrec)
     &          ,flxtime(2,3,mxrec)
     &          ,i1,i2
     &          ,iarg
     &          ,idir(2)
     &          ,iflx,itst,ipts,iq2,ival
     &          ,iostat
     &          ,iprf
     &          ,itmp
     &          ,it,iv,if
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
     &          ,wlimit
     &          ,z_m
     &          ,xp(mxp),yp(mxp)

      logical ::disable(npts)
     &         ,terr
     &         ,tmpflag
     &         ,ffound
     &         ,fl1use(nval,ntst,nflx)
     &         ,fl1inc(nval,ntst,nflx)
     &         ,fl2use(nval,npts,nflx)
     &         ,fl2inc(nval,npts,nflx)

      character(len=10):: valtmp(2)
      character(len=22):: dati,datf,datstr
      character(len=7):: flgname(nval,ntst)
      character(len=32):: token
      character(len=256):: fmt
      character(len=512):: qcconf
      character(len=512):: string
      character(len=512):: ff1name,intname,flxname,polname
      character(len=512):: outname,ff2name,sonname,filnam
      character(len=512):: opath,ppath
      character(len=2048):: line,outstr
c
c
c say hello
c
      write (*,*)
      write (*,*) 'EC_POST: EC-Pack postprocessing, Version '//version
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
      ff1name='flags1-ec.dat'
      ff2name='flags2-ec.dat'
      flxname='ec-flux.dat'
      qcconf='ec-frame.conf'
      outname='qced-flux.dat'
      polname='area.dat'
      d_0=0.
      disable=.false.
!       usetst=.false.
!       useval=.false.
!       usepts=.false.
      nex=0
      kill=2
c
c read stdin (ec-pack main config file syntax)
c
      iostat=0
      do while (iostat.eq.0)
c read line
        read (*,'(a)',iostat=iostat) line
        if (iostat.ne.0) exit
c strip pre/postprocessor prefix
        iprf=index(line,'//$')
        if (iprf.gt.1) then 
          line(iprf:len_trim(line)-3)=line(iprf+3:len_trim(line))//'   '
        else if (iprf.eq.1) then 
          line=line(4:len_trim(line))//'   '
        endif
c strip comments
        if (index(line,'//').gt.1) then 
          line=line(1:index(line,'//')-1)
        else if (index(line,'//').eq.1) then 
          line=''
        endif
c ignore lines without assignments
        if (line.eq.''.or.index(line,'=').eq.0) cycle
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
        case ('SonName')
          sonname=unquote(string)
          write (*,*) 'sonic calibartion  :',trim(sonname)
        case ('InterName')
          intname=unquote(string)
          write (*,*) 'interval file      :',trim(intname)
c extensions
        case ('QCConf')
          qcconf=unquote(string)
          write (*,*) 'qc config file     :',trim(qcconf)
        case ('QCOutName')
          outname=unquote(string)
          write (*,*) 'qc flux output file:',trim(outname)
        case ('FlagsNamePre')
          ff1name=unquote(string)
          write (*,*) 'preproc. flags file:',trim(ff1name)
        case ('FlagsNamePost')
          ff2name=unquote(string)
          write (*,*) 'postpr. flags file :',trim(ff2name)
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
            write (*,*) 'ERROR: excluded sector start >= end value'
            stop
          endif
          write (*,*) 'excluded sector #',nex
     &               ,'(',ex(1,nex),'--',ex(2,nex),')'
        case ('Displacement')
          line=unquote(string)
          read (line,*) d_0
          write (*,*) 'diplacement height  :',d_0,'m'
        case ('FlagUse')
          line=adjustl(unquote(string))
          iflx=flselect(line)
          call flagmat(nval,val,ntst,tst,line,fl1use(:,:,iflx))
          call flagmat(nval,val,npts,pts,line,fl2use(:,:,iflx))
          if (len_trim(line).gt.0) then 
            write (*,*) 'WARNING: unrecognized flag(s) '//
     &                  line//' for use with flux'//flx(iflx)
          endif
        case ('FlagInc')
          line=adjustl(unquote(string))
          iflx=flselect(line)
          call flagmat(nval,val,ntst,tst,line,fl1inc(:,:,iflx))
          call flagmat(nval,val,npts,pts,line,fl2inc(:,:,iflx))
          if (len_trim(line).gt.0) then 
            write (*,*) 'WARNING: unrecognized flag(s) '//
     &                  line//' increasing flux'//flx(iflx)
          endif
!         case ('UseTest')
!           line=unquote(string)
!           do while (len_trim(line).gt.0.and.line(1:1).eq.' ')
!             line=line(2:)
!           enddo
!           iflx=0
!           do i=1,nflx
! !             print *,flx(i),index(trim(line),flx(i))
!             if (index(trim(line),flx(i)).eq.1) then
!               iflx=i
!             endif
!           enddo
!           if (iflx.eq.0) then
!             write (*,*) 'WARNING: no flux selected: '//
!      &                  'using selected tests for all fluxes'
!             i1=1
!             i2=nflx
!           else
!             i1=iflx
!             i2=iflx
!           endif
!           do iflx=i1,i2
!             usetst(iflx,:)=.false.
!             do itst=1,ntst
!               if (index(trim(string),tst(itst)).gt.0) then
!                 usetst(iflx,itst)=.true.
!               endif
!             enddo
!             do ipts=1,npts
!               if (index(trim(string),pts(ipts)).gt.0) then
!                 usepts(iflx,ipts)=.true.
!               endif
!             enddo
!             line=flx(iflx)//' : '
!             do itst=1,ntst
!               if (usetst(iflx,itst)) line=trim(line)//' '//tst(itst)
!             enddo
!             line=trim(line)//' & '
!             do ipts=1,npts
!               if (usepts(iflx,ipts)) line=trim(line)//' '//pts(ipts)
!             enddo
!             write (*,*) 'user selected test used for ',trim(line)
!           enddo
!         case ('UseVal')
!           iflx=0
!           do i=1,nflx
!             if (index(trim(string),flx(i)).eq.1) then
!               iflx=i
!             endif
!           enddo
!           if (iflx.eq.0) then
!             write (0,*) 'WARNING no flux selected: '//
!      &                  'using selected input values for all fluxes'
!             i1=1
!             i2=nflx
!           else
!             i1=iflx
!             i2=iflx
!           endif
!           do iflx=i1,i2
!             useval(iflx,:)=.false.
!             do ival=1,nval
!               if (index(trim(string),val(ival)).gt.0) then
!                 useval(iflx,ival)=.true.
!               endif
!             enddo
!             line=flx(iflx)//' : '
!             do ival=1,nval
!               if (useval(iflx,ival)) line=trim(line)//' '//val(ival)
!             enddo
!             write (*,*) 'user selected values used for ',trim(line)
!           enddo
        end select
      enddo
c
c adjust paths
c
      if (len_trim(ppath).eq.0) ppath='.'
      if (len_trim(opath).eq.0) opath='.'
c
c get anemometer heigth from configuartion file
c
      filnam=trim(ppath)//'/'//trim(sonname)
      call getcalconfig(filnam,'QQZ',z_m)
      print *,'anemometer height is ',z_m,'m'
c
c quality check configuartion
c
      call postconfig(trim(ppath)//'/'//trim(qcconf))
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
            print *,trim(line)
            read (line,
     &         '(2(i3.3,x,i2.2,x,i2.2,x)'//
     &         ',a10,x,a8,x,a,x,a)')
!     &         ',f10.8,x,f8.2,x,a,x,a)')
     &         (inttime(1,i,ni),i=1,3),
     &         (inttime(2,i,ni),i=1,3),
     &         (valtmp(i),i=1,2)
c try reading
            read(valtmp(2),*,iostat=i) pp(ni) ! in Pa
c set to nan value, if read failed
            if (i.ne.0.or.isnan(pp(ni))) then
              if (ni.gt.1) then
                if (.not.isnan(pp(ni-1))) then
                  pp(ni)=pp(ni-1)
                else
                  pp(ni)=nan
                endif
              else
                pp(ni)=pnull
              endif
            endif
            print *,pp(ni)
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
      filnam=trim(opath)//'/'//trim(ff1name)
      open(23,file=trim(filnam),status="old")
      read (23,'(a)',iostat=iostat) line
      if (index(line,'ux__spk').ne.0.and.iostat.eq.0) then
c throw away time column names
        do i=1,6
          print *,"ignoring cloumn '"//line(1:index(line," ")-1)//"'"
          line=line(index(line," ")+1:len_trim(line))
        enddo
c read flag names
        do iv=1,nval
          do it=1,ntst
            flgname(iv,it)=line(1:index(line," ")-1)
            line=line(index(line," ")+1:len_trim(line))
            print *,"val",iv,"tst",it,"name '"//flgname(iv,itst)//"'"
            if (flgname(iv,itst).ne.val(iv)//'_'//tst(it)) then
              write (0,*) 'ERROR: expected ',
     &                    'flag ',val(iv)//'_'//tst(it),
     &                    ', got ',flgname(iv,itst)
              stop
            endif
          enddo
        enddo
c read flag values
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
c change strange error codes to "NAN"
            do while (index(line,'-1.#IND0').gt.0)
              i=index(line,'-1.#IND0')
              write (line(i:i+7),'(a8)') '     NaN'
            enddo
            do while (index(line,' 1.#QNAN').gt.0)
              i=index(line,' 1.#QNAN')
              write (line(i:i+7),'(a8)') '     NaN'
            enddo
c change "NAN" to NAN value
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
            flag2(:,itc,k)=2
          endif
          qm2(qmitw,k)=abs(itcwc-itcwm)/abs(itcwm)
          if (abs(itcwc-itcwm).gt.itclimit*abs(itcwm)) then
            print *,'ITC: w limit exeeded'
     &             ,itcwm,itcwc,abs(itcwc-itcwm)/abs(itcwm)
            flag2(:,itc,k)=2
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
          qm2(qmfkf,k)=in
          qm2(qmfkx,k)=xmax(k)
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
            flag2(ts,exe,k)=2
          endif
          if (E0_err(k).gt.E0_errthr) then
            print *,'exessive error in   latent heat flux:'
     &             ,E0_err(k)/abs(E0(k))*100.,'%'
            flag2(h2o,exe,k)=2
          endif
          if (C0_err(k).gt.C0_errthr) then
            print *,'exessive error in           CO2 flux:'
     &             ,C0_err(k)/abs(C0(k))*100.,'%'
            flag2(co2,exe,k)=2
          endif
          if (tauerr.gt.tauerrthr) then
            print *,'exessive error in      momentum flux:'
     &             ,tauerr/(rho(k)*u_st(k)**2)*100.,'%'
            flag2(ux:uy,exe,k)=2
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
          do iv=1,nval
            do it=1,itst
              if (fl1use(iv,it,iflx)) then
                flag(iflx,k)=max(flag(iflx,k),flag1(iv,it,k))
              endif
              if (fl1inc(iv,it,iflx)) then
                if  (flag1(iv,it,k).eq.2)
     &            flag(iflx,k)=min(2,flag(iflx,k)+1)
              endif
            enddo
            do it=1,ipts
              if (fl2use(iv,it,iflx)) then
                flag(iflx,k)=max(flag(iflx,k),flag2(iv,it,k))
              endif
              if (fl2inc(iv,it,iflx)) then
                if  (flag2(iv,it,k).eq.2)
     &            flag(iflx,k)=min(2,flag(iflx,k)+1)
              endif
            enddo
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
!       del=0
!       do k=1,nd
!         do iflx=1,nflx
!           flag(iflx,k)=0
!           do itst=1,ntst
!             do ival=1,nval
!               if (usetst(iflx,itst).and.useval(iflx,ival)) then
!                 flag(iflx,k)=max(flag(iflx,k),flag1(ival,itst,k))
!               endif
!             enddo
!           enddo
!           do ipts=1,npts
!               if (usepts(iflx,ipts)) then
!                 flag(iflx,k)=max(flag(iflx,k),flag2(iflx,ipts,k))
!               endif
!           enddo
!         enddo
!         if (flag(flt,k).ge.kill) then
!           u_st(k)=DUMMY
!           u_st_err(k)=DUMMY
!           del(flt)=del(flt)+1
!         endif
!         if (flag(flh,k).ge.kill) then
!           H0(k)=DUMMY
!           H0_err(k)=DUMMY
!           del(flh)=del(flh)+1
!         endif
!         if (flag(fle,k).ge.kill) then
!           E0(k)=DUMMY
!           E0_err(k)=DUMMY
!           del(fle)=del(fle)+1
!         endif
!         if (flag(flc,k).ge.kill) then
!           C0(k)=DUMMY
!           C0_err(k)=DUMMY
!           Cn(k)=DUMMY
!           Cn_err(k)=DUMMY
!           del(flc)=del(flc)+1
!         endif
!       enddo
c
c wite flags to flags file
c
      open(30,file=trim(opath)//'/'//trim(ff2name),status="replace")
      write (30,'(999(x,a))') 'doy1 h1 m1 doy2 h2 m2',
     &      ((val(iv)//'_'//pts(ipts),iv=1,nval),ipts=1,npts),
     &      (q2n(iq2),iq2=1,nq2)
           write (fmt,'(a,i3.3,a,i3.3,a)')
     &       '(2(i3.3,x,i2.2,x,i2.2,x),'
     &       ,nval*npts,'(x,i1),'
     &       ,nq2,'(x,g11.4))'
      do k=1,nd
        write(30,fmt)
     &       (flxtime(1,i,k),i=1,3),
     &       (flxtime(2,i,k),i=1,3),
     &       ((flag2(iv,ipts,k),iv=1,nval),ipts=1,npts),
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
     &          ' eliminated:',100.*real(del(iflx))/real(nd),'%'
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

c       real function itc_w(zeta)
c c Foken & Wichura 1996, Table 4
c       real , intent(in) :: zeta
c       real :: res
c       if (zeta.lt.-1.) then
c         res=2.00*(-zeta)**(1./6.)
c       elseif (zeta.lt.-0.0625) then
c         res=2.00*(-zeta)**(1./8.)
c       elseif (zeta.lt.0.) then
c         res=1.41
c       else
c         res=nan
c       endif
c       itc_w=res
c       end function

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

c       real function itc_t(zeta)
c c Foken & Wichura 1996, Table 4
c       real , intent(in) :: zeta
c       real :: res
c       if (zeta.lt.-1.) then
c         res=1.00*(-zeta)**(-1./3.)
c       elseif (zeta.lt.-0.0625) then
c         res=1.00*(-zeta)**(-1./4.)
c       elseif (zeta.lt.0.) then
c         res=0.50*(-zeta)**(-1./2.)
c       else
c         res=nan
c       endif
c       itc_t=res
c       end function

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
c c----------------------------------------------------------------------
c c Stability Functions
c c
c       real function phi_h(zeta)
c c Businger 1971, recacultated by Hostrom, 1988
c       real , intent(in) :: zeta
c       real :: res
c       if (zeta.gt.0) then
c         res=0.95+7.8*zeta
c       else if (zeta.lt.0) then
c         res=0.95*(1.-11.6*zeta)**(-1./2.)
c       else 
c         res=1.
c       endif
c       phi_h=res
c       end function
c 
c       real function phi_m(zeta)
c c Businger 1971, recacultated by Hostrom, 1988
c       real , intent(in) :: zeta
c       real :: res
c       if (zeta.gt.0) then
c         res=1.+6.0*zeta
c       else if (zeta.lt.0) then
c         res=(1.-19.3*zeta)**(-1./4.)
c       else 
c         res=1.
c       endif
c       phi_m=res
c       end function
c----------------------------------------------------------------------
      subroutine getcalconfig(calfile,calpar,calval)
      implicit none
      character(len=*),intent(in) :: calfile
      character (len=*),intent(in) :: calpar
      real, intent(out) :: calval
      character (len=1024) :: iline,inam
      integer :: iostat
      real :: value
      calval=nan
      open (28,file=calfile,status='old',iostat=iostat)
c if found use file else use defaults
      if (iostat.eq.0) then
        print *,'using sonic calibration file ',trim(calfile)
        do while (iostat.eq.0)
          read (28,'(a)',iostat=iostat) iline
c ignore comment lines and EOF
          if (iostat.eq.0.and.index(iline,'!').ne.1) then
c strip appended comments
            if (index(iline,'!').gt.1)
     &        iline=iline(1:index(iline,'!')-1)
            do while (iline(1:1).eq.' '.and.len_trim(iline).gt.1)
              iline=iline(2:len_trim(iline))
            enddo
            if (len_trim(iline).gt.0
     &         .and. index(iline,' ').lt.len_trim(iline)) then
              inam=iline((index(trim(iline),' ',.true.)+1)
     &                   :len_trim(iline))
              read (iline(1:(index(iline,' ')-1)),*) value
!               print *,index(trim(iline),' ',.true.)+1,len_trim(iline)
!      &               ,trim(inam),value
              if (trim(inam).eq.trim(calpar)) then
                calval=value
              endif
            endif
          endif
        enddo
      endif
      close(28)
      if (isnan(calval)) then
        print *,'WARNING: Calibration value "'//trim(calpar)//
     &          '" not found in '//trim(calfile)
      endif
      end subroutine getcalconfig
c----------------------------------------------------------------------
      subroutine postconfig(qccfile)
      implicit none
c
c get config values for quality checks
c
      character(len=*) :: qccfile
      character (len=2048) :: iline,inam,istr
      integer :: i,iostat,ival,iflx
      real :: value
      logical :: deftst(ntst),defpts(npts)
!      &         ,tmptst(nflx,ntst)
!      &         ,tmpval(nflx,nval)
!      &         ,tmppts(nflx,npts)

c
c
c first set defaults
c
c i. mean vertical wind
      wlimit=5.
c ii. integr. turb. characteristics after Foken & Wichura
      itclimit=0.3
c iii. excluded sector wind direction
c     no default
c iv. footprint model after Kormann & Meixner
c      z_m=36.
c      d_0=24.
      minfoot=0.75
c iv. exessive error
      Herrmin=15.
      Herrfac=0.3
      Eerrmin=15.
      Eerrfac=0.3
      Cerrmin=6.5E-8
      Cerrfac=0.3    
      terrmin=0.05
      terrfac=0.12
! c flux-flag dependecies
      line='ux__lim uy__lim uz__lim '//
     &     'ux__srv uy__srv uz__srv '//
     &     'ux__fws uy__fws '//
     &     'uz__mnw '//
     &     'ux__exs '//
     &     'ux__itc uz__itc'
      call flagmat(nval,val,ntst,tst,line,fl1use(:,:,flt))
      line='ts__lim uz__lim '//
     &     'ts__srv uz__srv '//
     &     'ts__fws '//
     &     'uz__mnw '//
     &     'ux__exs '//
     &     'ts__itc uz__itc'
      call flagmat(nval,val,ntst,tst,line,fl1use(:,:,flh))
      line='h2o_lim uz__lim '//
     &     'h2o_srv uz__srv '//
     &     'h2o_fws '//
     &     'h2o_lag '//
     &     'uz__mnw '//
     &     'ux__exs '//
     &     'uz__itc'
      call flagmat(nval,val,ntst,tst,line,fl1use(:,:,fle))
      line='co2_lim uz__lim '//
     &     'co2_srv uz__srv '//
     &     'co2_fws '//
     &     'co2_lag '//
     &     'uz__mnw '//
     &     'ux__exs '//
     &     'uz__itc'
      call flagmat(nval,val,ntst,tst,line,fl1use(:,:,flc))

! c     &           spk=1 ,res=2 ,drp=3 ,lim=4 ,mom=5 ,dis=6 ,nst=7 ,lag=8
! c     &          ,chr=9 ,mad=10,fws=11,cot=12,bet=13,vst=14,ftu=15,srv=16
!       deftst=(/.true.,.true.,.true.,.true.,.true.,.true.,.true.,.true.,
!      &.false.,.false.,.false.,.false.,.false.,.false.,.false.,.false./)
!       tmptst(flt,:)=deftst(:)
!       tmptst(flh,:)=deftst(:)
!       tmptst(fle,:)=deftst(:)
!       tmptst(flc,:)=deftst(:)
! c     &           ux=1,uy=2,uz=3,co2=4,h2o=5,ts=6,pres=7
! 
!       tmpval(flt,:)=(/.true.,.true.,.true.,
!      &                .false.,.false.,.false.,.false./)
!       tmpval(flh,:)=(/.true.,.true.,.true.,
!      &               .false.,.false.,.true.,.false./)
!       tmpval(fle,:)=(/.true.,.true.,.true.,
!      &                .false.,.true.,.true.,.false./)
!       tmpval(flc,:)=(/.true.,.true.,.true.,
!      &                .true.,.true.,.true.,.false./)
! c     &           mnw=1 ,itc=2 ,exs=3 ,fkm=4 ,exe=5
!       defpts=(/.false.,.false.,.true.,.false.,.false./)
!       tmppts(flt,:)=defpts(:)
!       tmppts(flh,:)=defpts(:)
!       tmppts(fle,:)=defpts(:)
!       tmppts(flc,:)=defpts(:)
c then read configuartion file if present
c
      open (29,file=qccfile,status='old',iostat=iostat)
c if found use file else use defaults
      if (iostat.eq.0) then
        print *,'using qc configuration file ',trim(qccfile)
        do while (iostat.eq.0)
          read (29,'(a)',iostat=iostat) iline
c ignore comment lines and EOF
          if (iostat.eq.0.and.index(iline,'#').ne.1) then
c strip appended comments
            if (index(iline,'#').gt.1)
     &        iline=iline(1:index(iline,'#')-1)
            do while (iline(1:1).eq.' '.and.len_trim(iline).gt.1)
              iline=iline(2:len_trim(iline))
            enddo
            if (len_trim(iline).gt.0
     &         .and. index(iline,' ').lt.len_trim(iline)) then
!               print *,trim(iline)
              inam=iline(1:(index(iline,' ')-1))
              istr=iline((index(iline,' ')+1):len_trim(iline))
              read(istr,*)value
              ival=nint(value)
              select case (trim(inam))
c i. mean vertical wind
              case ('wlimit')
                wlimit=value
c ii. integr. turb. characteristics after Foken & Wichura
              case ('itclimit')
                itclimit=value
c iii. excluded sector wind direction
c     set in main configutation file, if needed
c iv. footprint model after Kormann & Meixner
c      z_m=36.
c      d_0=24.
              case ('minfoot')
                minfoot=value
c iv. exessive error
              case ('terrmin')
                terrmin=value
              case ('terrfac')
                terrfac=value
              case ('herrmin')
                Herrmin=value
              case ('herrfac')
                Herrfac=value
              case ('eerrmin')
                Eerrmin=value
              case ('eerrfac')
                Eerrfac=value
              case ('cerrmin')
                Cerrmin=value
              case ('cerrfac')
                Cerrfac=value
c flux-flag dependecies
              case ('flaguse')
                line=adjustl(unquote(istr))
                iflx=flselect(istr)
                call flagmat(nval,val,ntst,tst,line,fl1use(:,:,iflx))
                call flagmat(nval,val,npts,pts,line,fl2use(:,:,iflx))
                if (len_trim(istr).gt.0) then 
                write (*,*) 'WARNING: config unrecognized flag(s) '//
     &                      line//' for use with flux'//flx(iflx)
                endif
              case ('flaginc')
                istr=adjustl(unquote(istr))
                iflx=flselect(istr)
                call flagmat(nval,val,ntst,tst,istr,fl1inc(:,:,iflx))
                call flagmat(nval,val,npts,pts,istr,fl2inc(:,:,iflx))
                if (len_trim(istr).gt.0) then 
                write (*,*) 'WARNING: conf unrecognized flag(s) '//
     &                       line//' increasing flux'//flx(iflx)
          endif
! c preprocessor tests
!               case ('usetstt')
!                 do i=1,ntst
!                   if (iand(ival,2**i).gt.0) then
!                     tmptst(flt,i)=.true.
!                   else
!                     tmptst(flt,i)=.false.
!                   endif
!                 enddo
!               case ('usetsth')
!                 do i=1,ntst
!                   if (iand(ival,2**i).gt.0) then
!                     tmptst(flh,i)=.true.
!                   else
!                     tmptst(flh,i)=.false.
!                   endif
!                 enddo
!               case ('usetste')
!                 do i=1,ntst
!                   if (iand(ival,2**i).gt.0) then
!                     tmptst(fle,i)=.true.
!                   else
!                     tmptst(fle,i)=.false.
!                   endif
!                 enddo
!               case ('usetstc')
!                 do i=1,ntst
!                   if (iand(ival,2**i).gt.0) then
!                     tmptst(flc,i)=.true.
!                   else
!                     tmptst(flc,i)=.false.
!                   endif
!                 enddo
! c input variable tests
!               case ('usevalt')
!                 do i=1,nval
!                   if (iand(ival,2**i).gt.0) then
!                     tmpval(flt,i)=.true.
!                   else
!                     tmpval(flt,i)=.false.
!                   endif
!                 enddo
!               case ('usevalh')
!                 do i=1,nval
!                   if (iand(ival,2**i).gt.0) then
!                     tmpval(flh,i)=.true.
!                   else
!                     tmpval(flh,i)=.false.
!                   endif
!                 enddo
!               case ('usevale')
!                 do i=1,nval
!                   if (iand(ival,2**i).gt.0) then
!                     tmpval(fle,i)=.true.
!                   else
!                     tmpval(fle,i)=.false.
!                   endif
!                 enddo
!               case ('usevalc')
!                 do i=1,nval
!                   if (iand(ival,2**i).gt.0) then
!                     tmpval(flc,i)=.true.
!                   else
!                     tmpval(flc,i)=.false.
!                   endif
!                 enddo
! c postprocessor tests
!               case ('useptst')
!                 do i=1,npts
!                   if (iand(ival,2**i).gt.0) then
!                     tmppts(flt,i)=.true.
!                   else
!                     tmppts(flt,i)=.false.
!                   endif
!                 enddo
!               case ('useptsh')
!                 do i=1,npts
!                   if (iand(ival,2**i).gt.0) then
!                     tmppts(flh,i)=.true.
!                   else
!                     tmppts(flh,i)=.false.
!                   endif
!                 enddo
!               case ('useptse')
!                 do i=1,npts
!                   if (iand(ival,2**i).gt.0) then
!                     tmppts(fle,i)=.true.
!                   else
!                     tmppts(fle,i)=.false.
!                   endif
!                 enddo
!               case ('useptsc')
!                 do i=1,npts
!                   if (iand(ival,2**i).gt.0) then
!                     tmppts(flc,i)=.true.
!                   else
!                     tmppts(flc,i)=.false.
!                   endif
!                 enddo
c flag kill value
              case ('kill')
                kill=nint(value)
!               case default
!                 print *,'WARNING: unkown config value: ',trim(inam)
              end select
            endif
          endif
        enddo
      else
        print *,'using qc configuration defaults'
      endif
! c 
! c skip flux-flag dependecies if user settings are found
!       do iflx=1,nflx
!         if (count(usetst(iflx,:))+count(useval(iflx,:)).eq.0) then
!           print *,'using tests  from qc configuration for '//flx(iflx)
!           usetst(iflx,:)=tmptst(iflx,:)
!           usepts(iflx,:)=tmppts(iflx,:)
!         else
!         endif
!         if (count(useval(iflx,:)).eq.0) then
!           print *,'using values from qc configuration for '//flx(iflx)
!           useval(iflx,:)=tmpval(iflx,:)
!         else
!         endif
!       enddo
      close(29)
      end subroutine
c----------------------------------------------------------------------
      integer function flselect(line)
      integer if
      logical ffound
      character(len=*) line
      ffound=.false.
      if=0
      do i=1,nflx
!        print *,flx(i),index(trim(line),flx(i))
        if (index(trim(line),flx(i)).eq.1) then
          if (.not.ffound) then
            iflx=i
            ffound=.true.
          else
            write (*,*) 'ERROR: >1 flux selected: '//
     &                  line
            stop
          endif
        endif
      enddo
      if (iflx.eq.0) then
        write (*,*) 'ERROR: no flux selected: '//
     &              line
        stop
      endif
      flselect=if
      end function
c----------------------------------------------------------------------
      subroutine flagmat(nx,xx,ny,yy,str,mat)
      integer nx,ny,ix,iy,i
      character(len=2048) str
      character(len=3) xx(nx),yy(ny)
      logical mat(nx,ny)
      mat=.false.
      do ix=1,nx
        do iy=1,ny
          i=index(line,xx(ix)//'_'//yy(iy))
          if (i.gt.0) then
            mat(ix,iy)=.true.
            str(i:i+6)="       "
          endif
        enddo
      enddo
      end subroutine
c----------------------------------------------------------------------
      end program ec_post
