c**********************************************************************
      program ec_post
c
c TODO List
c
c      comment declarations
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
      integer, parameter :: mxsrc=32
      integer, parameter :: noutval=24


      integer :: i,j,k
     &          ,del(nflx)
     &          ,flag1(nval,ntst,mxrec)
     &          ,flag2(nval,npts,mxrec)
     &          ,flag(nflx,mxrec)
     &          ,flagtmp(nflx)
     &          ,flgtime(2,3,mxrec)
     &          ,flxtime(2,3,mxrec)
     &          ,fverb
     &          ,iconf
     &          ,idir(2)
     &          ,iflx,ipts,iq2,ival
     &          ,iostat
     &          ,iotmp
     &          ,it,iv,if
     &          ,inttime(2,3,mxrec)
     &          ,kill
     &          ,nex
     &          ,ni,nf,nd
     &          ,np(mxsrc)
     &          ,nsrc
     &          ,tfn,tfval(nval*(ntst+npts))
     &          ,verb
      real  ::   dd(mxrec)
     &          ,ff(mxrec)
     &          ,tau(mxrec)
     &          ,tau_err(mxrec)
     &          ,H0(mxrec)
     &          ,H0_err(mxrec)
     &          ,E0(mxrec)
     &          ,E0_err(mxrec)
     &          ,C0(mxrec)
     &          ,C0_err(mxrec)
     &          ,Cn(mxrec)
     &          ,Cn_err(mxrec)
     &          ,u_st(mxrec)
     &          ,u_st_err(mxrec)
     &          ,cco2(mxrec)
     &          ,cco2_err(mxrec)
     &          ,molco2(mxrec)
     &          ,molco2_err(mxrec)
     &          ,L_st(mxrec)
     &          ,pp(mxrec)
     &          ,q(mxrec)
     &          ,rho(mxrec)
     &          ,sigma(nval,mxrec)
     &          ,Tl(mxrec)
     &          ,Theta(mxrec)
     &          ,Theta_v(mxrec)
     &          ,wmean(mxrec)
     &          ,xmax(mxrec)
      real  ::   a_theta
     &          ,C0_errthr,Cerrmin,Cerrfac
     &          ,d_0
     &          ,ditc
     &          ,E0_errthr,Eerrmin,Eerrfac
     &          ,ex(2,mxp)
     &          ,f
     &          ,H0_errthr,Herrmin,Herrfac
     &          ,in(mxsrc,mxrec)
     &          ,itcm,itcc
     &          ,itclim1,itclim2,itchmin
     &          ,lat,lon
     &          ,minfoot
     &          ,outval(noutval)
     &          ,qm2(nq2,mxrec)
     &          ,q_st
     &          ,T_st
     &          ,tauerr
     &          ,tauerrthr,terrmin,terrfac
     &          ,wlimit1,wlimit2
     &          ,z_m
     &          ,xp(mxsrc,mxp),yp(mxsrc,mxp)
     &          ,xtmp,ytmp
      logical ::disable(npts)
     &         ,terr

      character(len=10):: valtmp(2)
      character(len=7):: flgname(nval,ntst),tfnam(nval*(ntst+npts))
      character(len=32):: token
      character(len=256):: fmt
      character(len=512):: qcconf
      character(len=512):: string
      character(len=512):: ff1name,intname,flxname,polname,poltmp
      character(len=512):: outname,ff2name,sonname,filnam
      character(len=512):: opath,ppath
      character(len=1024):: srcstr
      character(len=2048):: line
      character(len=2048):: frules(nflx),irules
      character(len=2048):: frutmp(nflx),irutmp
c
      verb=1
c
c say hello
c
      if (verb.gt.0) then
       write (*,*)
       write (*,*) 'EC_POST: EC-Pack postprocessing, Version '//version
       write (*,*) '(c) 2011 '//
     &            'Clemens Druee, Umweltmeteorologie, Uni Trier'
       write (*,*)
c     look at the clock
       write (*,*)'started at ',Ctime(int(time8()))
      endif
c
c default settings
c
      opath='tmp'
      ppath='ec-flux-conf'
      intname='inter-ec.dat'
      ff1name='flags1-ec.dat'
      ff2name='flags2-ec.dat'
      flxname='ec-flux.dat'
      qcconf='-'
      sonname='-'
      outname='qced-flux.dat'
      polname='area.dat'
      lat=nan
      lon=nan
      d_0=0.
      disable=.false.
      frules=""
      irules=""
      nsrc=0
      nex=0
      kill=2
c
c read stdin (ec-pack main config file syntax)
c
      if (verb.gt.0) write (*,*) 'read main configuration'
      call conf2buf(cfgfid) ! => nconf,conftok,confval
      if (verb.gt.0) write (*,*) '... done'
c
      do iconf = 1,nconf
c interpret data
        token=upcase(trim(conftok(iconf)))
        string=trim(confval(iconf))
c paths
        if (trim(token).eq.upcase('OutDir')) then
          opath=unquote(string)
          if (opath(len_trim(opath):len_trim(opath)).eq.'/') then
            opath=opath(1:len_trim(opath)-1)
          endif
          if(verb.gt.0) write(*,*) 'output path        :',trim(opath)
        else if (trim(token).eq.upcase('FluxName')) then
          flxname=unquote(string)
          if(verb.gt.0) write(*,*) 'ec-flux data file  :',trim(flxname)
        else if (trim(token).eq.upcase('Parmdir')) then
          ppath=unquote(string)
          if (ppath(len_trim(ppath):len_trim(ppath)).eq.'/') then
            ppath=ppath(1:len_trim(ppath)-1)
          endif
          if(verb.gt.0) write(*,*) 'param. path        :',trim(ppath)
        else if (trim(token).eq.upcase('SonName')) then
          sonname=unquote(string)
          if(verb.gt.0) write(*,*) 'sonic calibration  :',trim(sonname)
        else if (trim(token).eq.upcase('InterName')) then
          intname=unquote(string)
          if(verb.gt.0) write(*,*) 'interval file      :',trim(intname)
c extensions
        else if (trim(token).eq.upcase('QCConf')) then
          qcconf=unquote(string)
          if(verb.gt.0) write(*,*) 'qc config file     :',trim(qcconf)
        else if (trim(token).eq.upcase('QCOutName')) then
          outname=unquote(string)
          if(verb.gt.0) write(*,*) 'qc flux output file:',trim(outname)
        else if (trim(token).eq.upcase('FlagsNamePre')) then
          ff1name=unquote(string)
          if(verb.gt.0) write(*,*) 'preproc. flags file:',trim(ff1name)
        else if (trim(token).eq.upcase('FlagsNamePost')) then
          ff2name=unquote(string)
          if(verb.gt.0) write(*,*) 'postpr. flags file :',trim(ff2name)
        else if (trim(token).eq.upcase('QCdisable')) then
          do i=1,npts
            if (index(trim(string),pts(i)).gt.0) then
              disable(i)=.true.
              if(verb.gt.0) write(*,*) 'disabled post test '//pts(i)
            endif
          enddo
        else if (trim(token).eq.upcase('SourceArea')) then
          polname=unquote(string)
          if(verb.gt.0)
     &       write(*,*) 'source area polygon file  :',trim(polname)
        else if (trim(token).eq.upcase('ExcludeSector')) then
          line=unquote(string)
          nex=nex+1
          read(line,*) ex(1,nex),ex(2,nex)
          if (ex(1,nex).ge.ex(2,nex)) then
            if(verb.gt.0)
     &        write(*,*) 'ERROR: excluded sector start >= end value'
            stop
          endif
          if(verb.gt.0) write(*,*) 'excluded sector #',nex
     &               ,'(',ex(1,nex),'--',ex(2,nex),')'
        else if (trim(token).eq.upcase('InstLatLon')) then
          line=unquote(string)
          do while (index(line,",").gt.0)
            line(index(line,","):index(line,","))=" "
          enddo
          read (line,*) lat,lon
          if(verb.gt.0) write(*,*) 'instrument position lat: ',lat,'°',
     &                ' lon: ',lon,'°'
        else if (trim(token).eq.upcase('Displacement')) then
          line=unquote(string)
          read (line,*) d_0
          if(verb.gt.0) write(*,*) 'diplacement height  :',d_0,'m'
        else if (trim(token).eq.upcase('FlagRules')) then
          line=unquote(string)
          iflx=-1
          do i=1,nflx
!             write (*,*)flx(i),index(trim(line),flx(i))
            if (index(line,flx(i)).eq.1) then
            iflx=i
            endif
          enddo
          if (iflx.gt.0) then
            frules(iflx)=adjustl(line(4:))
            write (*,*)'FlagRules for ',flx(iflx),':',frules(iflx)
          else
            if(verb.gt.0) write(*,*)'ERROR: no flux in flagrule:'//line
          endif
        else if (trim(token).eq.upcase('InterRules')) then
          irules=unquote(string)
          if(verb.gt.0) write(*,*)'InterRules:',trim(irules)
        endif
      enddo
c
c adjust paths
c
      if (len_trim(ppath).eq.0) ppath='.'
      if (len_trim(opath).eq.0) opath='.'
      if (direxist(opath,.true.)) then
         if(verb.gt.0) write(*,*) 'output directory present:'
         if(verb.gt.0) write(*,*) '  '//trim(opath)
      endif
c
c get anemometer heigth from configuartion file
c
      call getcalconfig(sonname,ppath,sonprefix,'QQZ',z_m)
      write (*,*)'anemometer height is ',z_m,'m'
c
c quality check configuartion
c
      call postconfig(trim(qcconf),trim(ppath),qc_prefix)
c
c do some checks if confugration is consistent
c
      if (.not.disable(itc)) then
        if (isnan(lat).or.abs(lat).gt.90.) then
          write(0,*)'ERROR: itc test activated but latitude is invalid'
          write(0,'(a,x,f7.3)')'       lat =',lat
          stop
        endif
      endif
c
c read data
c
c interval file
c
      filnam=trim(ppath)//'/'//trim(intname)
      open(intfid,file=trim(filnam),status="old")
      read (intfid,'(a)',iostat=iostat) line
      if (index(line,'ncfile').ne.0.and.iostat.eq.0) then
        ni=0
        do while (iostat.eq.0)
          read (intfid,'(a)',iostat=iostat) line
          if (iostat.eq.0) then
            ni=ni+1
            write (*,*)trim(line)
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
!             write (*,*)pp(ni)
          endif
        enddo
        if(verb.gt.0)
     &    write(*,*)'read ',ni,' intervals from '//trim(filnam)
      else
        write (0,*) 'ERROR: interval file missing or corrupt'
     &              //':'//trim(filnam)
        stop
      endif
      close(intfid)
c
c flags file
c
      filnam=trim(opath)//'/'//trim(ff1name)
      open(flgfid,file=trim(filnam),status="old")
      read (flgfid,'(a)',iostat=iostat) line
      if (index(line,'ux__spk').ne.0.and.iostat.eq.0) then
c throw away time column names
        line=adjustl(line)
        do i=1,6
         write (*,*)"ignoring cloumn '"//line(1:index(line," ")-1)//"'"
         line=line(index(line," ")+1:len_trim(line))
        enddo
c read flag names
        do it=1,ntst
          do iv=1,nval
            flgname(iv,it)=line(1:index(line," ")-1)
            line=line(index(line," ")+1:len_trim(line))
            write (*,*)"val",iv,"tst",it,"name '"//flgname(iv,it)//"'"
            if (flgname(iv,it).ne.val(iv)//'_'//tst(it)) then
              write (0,*) 'ERROR: expected ',
     &                    'flag ',val(iv)//'_'//tst(it),
     &                    ', got ',flgname(iv,it)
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
          read (flgfid,'(a)',iostat=iostat) line
          if (iostat.eq.0) then
            nf=nf+1
            read (line,trim(fmt))
     &       (flgtime(1,i,nf),i=1,3),
     &       (flgtime(2,i,nf),i=1,3),
     &       ((flag1(iv,it,nf),iv=1,nval),it=1,ntst)
          endif
        enddo
        if(verb.gt.0) write(*,*)'read ',nf,' flags from '//trim(filnam)
      else
        write (0,*) 'ERROR: flags file missing or corrupt'
     &              //':'//trim(filnam)
        stop
      endif
      close(flgfid)
c
c flux data file
c
      filnam=trim(opath)//'/'//trim(flxname)
      open(flxfid,file=trim(filnam),status="old")
      read (flxfid,'(a)',iostat=iostat) line
      if (index(line,'EC_NCDF').eq.0) then
        write (0,*) 'ERROR: flux data file is corrupt'
        stop
      endif
      read (flxfid,'(a)',iostat=iostat) line
c old format          dMeanW           #CO2
      if (index(line,'dMeanW           #CO2').ne.0
     &    .and.iostat.eq.0) then
        if(verb.gt.0) write(*,*) 'old flux data format recognized'
        nd=0
        read (flxfid,*)
        do while (iostat.eq.0)
          fmt='(2(I3,1X,2(I2,1X)),9(I6,1X),2(I5,1X),'//
     &        '29(2(G15.5:,1X)),'//
     &        'I13,  1X,'//
     &        '7(2(G15.5:,1X)), 4(I15,1X), 12(G15.5:,1X))'
          read(flxfid,'(a)',iostat=iostat) line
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
        if (Phys(QPDirFrom).ne.DUMMY) then
          dd(nd)=real(Phys(QPDirFrom))
        else
          dd(nd)=nan
        endif
        if (Mean(U).ne.DUMMY) then
          ff(nd)=real(Mean(U))
        else
          ff(nd)=nan
        endif
        if (Phys(QPTau).ne.DUMMY) then
          tau(nd)=real(Phys(QPTau))
        else
          tau(nd)=nan
        endif
        if (Phys(QPHSonic).ne.DUMMY) then
          H0(nd)=real(Phys(QPHSonic))
        else
          H0(nd)=nan
        endif
        if (Phys(QPSumLvE).ne.DUMMY) then
          E0(nd)=real(Phys(QPSumLvE))
        else
          E0(nd)=nan
        endif
        if (Phys(QPSumFCO2).ne.DUMMY) then
          C0(nd)=real(Phys(QPSumFCO2))
        else
          C0(nd)=nan
        endif
        if (dPhys(QPTau).ne.DUMMY) then
          tau_err(nd)=real(dPhys(QPTau))
        else
          tau_err(nd)=nan
        endif
        if (dPhys(QPHSonic).ne.DUMMY) then
          H0_err(nd)=real(dPhys(QPHSonic))
        else
          H0_err(nd)=nan
        endif
        if (dPhys(QPSumLvE).ne.DUMMY) then
          E0_err(nd)=real(dPhys(QPSumLvE))
        else
          E0_err(nd)=nan
        endif
        if (dPhys(QPSumFCO2).ne.DUMMY) then
          C0_err(nd)=real(dPhys(QPSumFCO2))
        else
          C0_err(nd)=nan
        endif
        if (Phys(QPUstar).ne.DUMMY) then
          u_st(nd)=real(Phys(QPUstar))
        else
          u_st(nd)=nan
        endif
        if (dPhys(QPUstar).ne.DUMMY) then
          u_st_err(nd)=real(dPhys(QPUstar))
        else
          u_st_err(nd)=nan
        endif
        if (Std(U).ne.DUMMY) then
          sigma(ux,nd)=real(Std(U))
        else
          sigma(ux,nd)=nan
        endif
        if (Std(V).ne.DUMMY) then
          sigma(uy,nd)=real(Std(V))
        else
          sigma(uy,nd)=nan
        endif
        if (Std(W).ne.DUMMY) then
          sigma(uz,nd)=real(Std(W))
        else
          sigma(uz,nd)=nan
        endif
        if (Std(specCO2).ne.DUMMY) then
          sigma(co2,nd)=real(Std(specCO2))
        else
          sigma(co2,nd)=nan
        endif
        if (Std(SpecHum).ne.DUMMY) then
          sigma(h2o,nd)=real(Std(SpecHum))
        else
          sigma(h2o,nd)=nan
        endif
        if (Std(Tsonic).ne.DUMMY) then
          sigma(ts,nd)=real(Std(Tsonic))
        else
          sigma(ts,nd)=nan
        endif
        if (Mean(TSonic).ne.DUMMY) then
          Tl(nd)=real(Mean(TSonic))
        else
          Tl(nd)=nan
        endif
        if (Mean(SpecHum).ne.DUMMY) then
          q(nd)=real(Mean(SpecHum))
        else
          q(nd)=nan
        endif
        if (Mean(rhoco2).ne.DUMMY) then
          cco2(nd)=real(Mean(rhoco2))
        else
          cco2(nd)=nan
        endif
        if (dMean(rhoco2).ne.DUMMY) then
          cco2_err(nd)=real(dMean(rhoco2))
        else
          cco2_err(nd)=nan
        endif
        if (Mean(W).ne.DUMMY) then
          wmean(nd)=real(Mean(W))
        else
          wmean(nd)=nan
        endif
c void values if there are zero input data
c because ECPACK spits out zero as mean value instead of DUMMY
!              write (*,*)"H0(nd)=",H0(nd)
c           #u = 0 / #v = 0
            if (Mok(U).eq.0.or.Mok(V).eq.0) then
!               write (*,*) "(Mok(U).eq.0.or.Mok(V).eq.0)"
              dd(nd)=nan
              ff(nd)=nan
              tau(nd)=nan
              tau_err(nd)=nan
              u_st(nd)=nan
              u_st_err(nd)=nan
              sigma(ux,nd)=nan
              sigma(uy,nd)=nan
            endif
c           #w = 0
            if (Mok(W).eq.0) then
!               write (*,*)"(Mok(W).eq.0)"
              tau(nd) = nan
              H0(nd) = nan
              E0(nd) = nan
              C0(nd) = nan
              tau_err(nd) = nan
              H0_err(nd) = nan
              E0_err(nd) = nan
              C0_err(nd) = nan
              u_st(nd) = nan
              u_st_err(nd) = nan
              sigma(uz,nd) = nan
              wmean(nd) = nan
            endif
c           #Tson = 0
            if (Mok(TSonic).eq.0) then
!               write (*,*)"(Mok(TSonic).eq.0)"
              H0(nd) = nan
              H0_err(nd) = nan
              sigma(ts,nd) = nan
              Tl(nd) = nan
            endif
c           #RhoV = 0 / #q = 0
            if (Mok(Humidity).eq.0.or.Mok(SpecHum).eq.0) then
!               write (*,*)"(Mok(Humidity).eq.0.or.Mok(SpecHum).eq.0)"
              E0(nd) = nan
              E0_err(nd) = nan
              sigma(h2o,nd) = nan
              q(nd) = nan
            endif
c           #w = 0
            if (Mok(rhoco2).eq.0) then
!               write (*,*)"(Mok(rhoco2).eq.0)"
              C0(nd) = nan
              C0_err(nd) = nan
              sigma(co2,nd) = nan
              cco2(nd) = nan
              cco2_err(nd) = nan
            endif
!              write (*,*)"H0(nd)=",H0(nd)
! c           #w = 0
!             if (Mok(1).eq.0.or.Mok(2).eq.0) then
!               dd(nd) = nan
!               ff(nd) = nan
!               tau(nd) = nan
!               H0(nd) = nan
!               E0(nd) = nan
!               C0(nd) = nan
!               tau_err(nd) = nan
!               H0_err(nd) = nan
!               E0_err(nd) = nan
!               C0_err(nd) = nan
!               u_st(nd) = nan
!               u_st_err(nd) = nan
!               sigma(ux,nd) = nan
!               sigma(uy,nd) = nan
!               sigma(uz,nd) = nan
!               sigma(co2,nd) = nan
!               sigma(h2o,nd) = nan
!               sigma(ts,nd) = nan
!               Tl(nd) = nan
!               q(nd) = nan
!               cco2(nd) = nan
!               cco2_err(nd) = nan
!               wmean(nd) = nan
!             endif
c derived variables
            if (notnan(Tl(nd)).and.notnan(pp(nd))) then
              Theta(nd)=Tl(nd)*(pnull/pp(nd))**(R_L/cp)
            else
              Theta(nd) = nan
            endif
!              write (*,*)"Theta(nd) = ",Theta(nd)
            if (notnan(tau(nd)).and.
     &          notnan(u_st(nd)).and.u_st(nd).ne.0.) then
              rho(nd)=tau(nd)/(u_st(nd)**2)
            else
              rho(nd) = nan
            endif
!              write (*,*)"rho(nd) = ",rho(nd)
            if (notnan(Theta(nd)).and.notnan(q(nd))) then
              Theta_v(nd)=Theta(nd)*(1.+0.61*q(nd))
            else
              Theta_v(nd) = nan
            endif
!              write (*,*)"Theta_v(nd) = ",Theta_v(nd)
            if (notnan(Theta(nd))) then
              a_theta=0.61*cp*Theta(nd)/L_v
            else
              a_theta = nan
            endif
!              write (*,*)"a_theta = ",a_theta
            if (notnan(u_st(nd)).and.
     &          notnan(Theta_v(nd)).and.
     &          notnan(H0(nd)).and.
     &          notnan(a_theta).and.
     &          notnan(E0(nd)).and.
     &          notnan(rho(nd))) then
!              write (*,*)"L_st feucht",Theta_v(nd),notnan(Theta_v(nd))
              L_st(nd)=-(u_st(nd)**3*Theta_v(nd))/
     &               (kappa*g*(H0(nd)+a_theta*E0(nd))/(rho(nd)*cp))
            else if (notnan(u_st(nd)).and.
c calculate Obukhov lenght for dry air if humidity measurement missing
     &          notnan(Theta(nd)).and.
     &          notnan(H0(nd)).and.
     &          notnan(rho(nd))) then
              L_st(nd)=-(u_st(nd)**3*Theta(nd))/
     &               ((kappa*g*(H0(nd)+0.07*0.))/(rho(nd)*cp))
!              write (*,*)"L_st trocken"
            else
              L_st(nd) = nan
!              write (*,*)"L_st nix"
            endif
!              write (*,*)"L_st(nd) = ",L_st(nd)
c convert kg_m^-2_m^-1 to mumol_m^-2_s^-1
            if (notnan(C0(nd))) then
              Cn(nd)=1000000./0.044*C0(nd)
            else
              Cn(nd) = nan
            endif
            if (notnan(C0_err(nd))) then
              Cn_err(nd)=(1000000./0.044)*C0_err(nd)
            endif
c convert kg_m^-3 to mumol/mol
            if (notnan(cco2(nd)).and.
     &          notnan(Tl(nd)).and.
     &          notnan(pp(nd))) then
!             M(co2)=44g/mol
!             n(co2)=rho(co2)/M(co2)
!             M(air)=28.96
!             R(air)=287.102
!             n(air)=rho(air)/M(air) = p/(RT*M) = p/T * 1/RM(air)
!             n(co2)/n(air)=[rho(co2)*T*R(air)*M(air)]/[M(co2)*p]
              molco2(nd)=(cco2(nd)*287.102*28.96*Tl(nd))/(pp(nd)*44.01)
              molco2(nd)=molco2(nd)*1000000. ! mol/mol -> umol/mol            
            else
              molco2(nd) = nan
            endif
            if (notnan(cco2_err(nd)).and.
     &          notnan(Tl(nd)).and.
     &          notnan(pp(nd))) then
              molco2_err(nd)=(cco2_err(nd)*287.102*28.96*Tl(nd))
     &                      /(pp(nd)*44.01)
              molco2_err(nd)=molco2_err(nd)*1000000. ! mol/mol->umol/mol
            else
              molco2_err(nd) = nan
            endif
          endif
        enddo
        if(verb.gt.0)
     &    write(*,*) 'read ',nf,' flux data from '//trim(filnam)
      else
        write (0,*) 'ERROR: flux data file missing or corrupt'
     &              //':'//trim(filnam)
        stop
      endif
      close(flxfid)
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
!           write (*,*)(flxtime(1,j,i),j=1,3),'=/=',(flgtime(1,j,i),j=1,3)
          stop
        endif
        do j=1,3
          if (flxtime(1,j,i).ne.inttime(1,j,i)) terr=.true.
        enddo
        if (terr) then
          write (0,'(a,x,i3,2(x,i2))')
     &      'ERROR: flux data and interval time inconsistent at:',
     &      (flxtime(1,j,i),j=1,3)
         write (*,*)(flxtime(1,j,i),j=1,3),'=/=',(inttime(1,j,i),j=1,3)
          stop
        endif
      enddo
      if(verb.gt.0) write(*,*) 'file time consitency checked ok'
c
c read source area
c
      if (.not.disable(fkm)) then
        nsrc=0
        poltmp=polname
c       loop files
        do while (len_trim(poltmp).gt.0)
          poltmp=adjustl(poltmp)
          nsrc=nsrc+1
          np(nsrc)=0
          if (index(poltmp,",")>0) then
            j=index(poltmp,",")-1
          else
            j=len_trim(poltmp)
          endif
          filnam=trim(ppath)//'/'//trim(poltmp(1:j))
          open(polfid,file=trim(filnam),status="old")
          iostat=0
          do while (iostat.eq.0)
            read (polfid,'(a)',iostat=iostat) line
c ignore pure comment lines and EOF
            if (iostat.eq.0) then
c strip leading blanks
              line=adjustl(line)
c strip appended comments
              if (index(line,'#').eq.1) then
                line=""
              else if (index(line,'#').gt.1) then
                line=line(1:index(line,'#')-1)
              endif
              if (len_trim(line).gt.0) then
                read (line,*,iostat=iotmp) xtmp,ytmp
              else
                iotmp=-1
              endif
              if (iotmp.eq.0) then
                xp(nsrc,np(nsrc)+1)=xtmp
                yp(nsrc,np(nsrc)+1)=ytmp
                np(nsrc)=np(nsrc)+1
                write (*,*)'source polygon #',nsrc,":"
     &                 ,np(nsrc),xp(nsrc,np(nsrc)),yp(nsrc,np(nsrc))
              else
                write (*,*)'ignoring coordinate :',trim(line)
              endif
            endif
          enddo
          close(polfid)
          if (index(poltmp,",")>0) then
            poltmp=poltmp(index(poltmp,",")+1:len_trim(poltmp))
          else
            poltmp=""
          endif
        enddo
      endif
c
c Quality checks
c
      flag2=0
      do k=1,nd
          write (*,*)'post-processing:',(flxtime(1,j,k),j=1,3)
c i. mean vertical wind
        if (.not.disable(mnw)) then
!           write (*,*)(flxtime(1,j,k),j=1,3),abs(wmean(k))
          qm2(qmmnw,k)=abs(wmean(k))
          if (notnan(wmean(k))) then
           if (abs(wmean(k)).gt.wlimit1) then
            write (*,*)'mean w: limit1 exeed at',(flxtime(1,j,k),j=1,3)
            flag2(:,mnw,k)=1
           endif
           if (abs(wmean(k)).gt.wlimit2) then
            write (*,*)'mean w: limit2 exeed at',(flxtime(1,j,k),j=1,3)
            flag2(:,mnw,k)=2
           endif
          else
            write (*,*)'mean w: missing',(flxtime(1,j,k),j=1,3)
            flag2(:,mnw,k)=2
          endif
        endif
c ii. integr. turb. characteristics after Foken & Wichura
        if (.not.disable(itc)) then
          f=2.*omega*sin(lat*deg2rad)
          if (notnan(H0(k)).and.
     &        notnan(rho(k)).and.rho(k).ne.0..and.
     &        notnan(u_st(k)).and.u_st(k).ne.0.) then
            T_st=H0(k)/(rho(k)*cp*u_st(k))
          else
            T_st = nan
          endif
          if (notnan(E0(k)).and.
     &        notnan(rho(k)).and.rho(k).ne.0..and.
     &        notnan(u_st(k)).and.u_st(k).ne.0.) then
            q_st=E0(k)/(rho(k)*L_v*u_st(k))
          else
            q_st = nan
          endif
!           write (*,*)'qcitc',(z_m-d_0)/L_st(k),u_st(k),T_st,q_st
          do ival=1,6
            itcm = nan
            itcc = nan
            if (ival.eq.ux) then
c             test u
              if (notnan(sigma(ux,k)).and.
     &           notnan(u_st(k)).and.u_st(k).ne.0..and.
     &           notnan(L_st(k)).and.L_st(k).ne.0.) then
                itcm=sigma(ux,k)/u_st(k)
                itcc=itc_u((z_m-d_0)/L_st(k),u_st(k),f)
              else
                itcm=nan
                itcc=nan
              endif
            elseif (ival.eq.uz) then
c             test w
              if (notnan(sigma(uz,k)).and.
     &           notnan(u_st(k)).and.u_st(k).ne.0..and.
     &           notnan(L_st(k)).and.L_st(k).ne.0.) then
                itcm=sigma(uz,k)/u_st(k)
                itcc=itc_w((z_m-d_0)/L_st(k),u_st(k),f)
              else
                itcm=nan
                itcc=nan
              endif
            elseif (ival.eq.h2o) then
c             test q
              if (notnan(sigma(h2o,k)).and.
     &           notnan(q_st).and.q_st.ne.0..and.
     &           notnan(L_st(k)).and.L_st(k).ne.0.) then
                itcm=abs(sigma(h2o,k)/q_st)
                itcc=itc_t((z_m-d_0)/L_st(k))
              else
                itcm=nan
                itcc=nan
              endif
            elseif (ival.eq.ts) then
c             test t
              if (notnan(sigma(ts,k)).and.
     &           notnan(T_st).and.T_st.ne.0..and.
     &           notnan(L_st(k)).and.L_st(k).ne.0.) then
                if (abs(H0(k)).lt.itchmin) then
c                dont appply test if  if |H0| > 10 W/m^2
                  itcm=1.
                  itcc=1.
                else
                  itcm=abs(sigma(ts,k)/T_st)
                  itcc=itc_t((z_m-d_0)/L_st(k))
                endif
              else
                itcm=nan
                itcc=nan
              endif
            else
c             no test for v and co2
              itcm=1.
              itcc=1.
            endif
            if (notnan((itcc)).and.
     &          notnan(itcm).and.itcm.ne.0) then
              ditc=abs(itcc-itcm)/abs(itcc)
              if (ditc/=ditc) then
                write(*,*)'WARNING: ITC unexplained nan in',val(ival)
              endif
            else
              ditc = nan
c              write(*,*)'!!   explained nan:',val(ival),itcm,itcc
            endif
c            if (ival.eq.ux.or.ival.eq.uz) then
c              write(*,*)'z_m',z_m,' d_0',d_0,' L_st(k)',L_st(k)
c              write(*,*)'z/L',(z_m-d_0)/L_st(k),' u*',u_st(k),' f',f
c            endif
            if (ival.eq.1) then
              qm2(qmitu,k)=ditc
            elseif (ival.eq.3) then
              qm2(qmitw,k)=ditc
            elseif (ival.eq.5) then
              qm2(qmitq,k)=ditc
            elseif (ival.eq.6) then
              qm2(qmitt,k)=ditc
            endif
!             write (*,*)val(ival),sigma(ival,k),ditc
            if (ditc.gt.itclim1) then
              flag2(ival,itc,k)=1
            endif
            if (ditc.gt.itclim2) then
              write (*,*)'ITC: limit exeeded ',val(ival),ditc
              flag2(ival,itc,k)=2
            else if (isnan(ditc)) then
              write (*,*)'ITC: undefined ',val(ival)
              flag2(ival,itc,k)=1
            endif
          enddo
        endif
c iii. excluded sector wind direction
        if (.not.disable(exs)) then
          if (nex.gt.0) then
            do i=1,nex
              if (dd(k).gt.ex(1,i).and.dd(k).lt.ex(2,i)) then
                flag2(:,exs,k)=2
                write (*,*)'wind direction from excluded sector:'
     &                 ,dd(k)
              endif
            enddo
          endif
        endif
c iv. footprint model after Kormann & Meixner
        if (.not.disable(fkm)) then
          if (notnan(dd(k)).and.
     &        notnan(ff(k)).and.ff(k).gt.0..and.
     &        notnan(sigma(uz,k)).and.sigma(uz,k).gt.0..and.
     &        notnan(u_st(k)).and.u_st(k).gt.0..and.
     &        notnan(L_st(k))) then
            call int_phi(nsrc,xp,yp,np,dd(k)
     &                ,z_m-d_0,sigma(uz,k),ff(k),u_st(k),L_st(k)
     &                ,in(:,k),xmax(k))
            qm2(qmfkf,k)=in(1,k)
            qm2(qmfkx,k)=xmax(k)
            if (in(1,k).lt.minfoot) then
              write (*,*)'footprint (K&M) off source #1 area'
     &               ,in(1,k)
              flag2(:,fkm,k)=2
!             else
!               write (*,*)'footprint (K&M) fraction:      '
!      &               ,in
            endif
          else
            qm2(qmfkf,k)=0.
            qm2(qmfkx,k)=0.
            write (*,*)'footprint (K&M) indefinite'
            flag2(:,fkm,k)=2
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
            write (*,*)'exessive error in sensible heat flux:'
     &             ,H0_err(k)/abs(H0(k))*100.,'%'
            flag2(ts,exe,k)=2
          endif
          if (E0_err(k).gt.E0_errthr) then
            write (*,*)'exessive error in   latent heat flux:'
     &             ,E0_err(k)/abs(E0(k))*100.,'%'
            flag2(h2o,exe,k)=2
          endif
          if (C0_err(k).gt.C0_errthr) then
            write (*,*)'exessive error in           CO2 flux:'
     &             ,C0_err(k)/abs(C0(k))*100.,'%'
            flag2(co2,exe,k)=2
          endif
          if (tauerr.gt.tauerrthr) then
            write (*,*)'exessive error in      momentum flux:'
     &             ,tauerr/(rho(k)*u_st(k)**2)*100.,'%'
            flag2(ux:uy,exe,k)=2
          endif
        endif
        !call flush()
      enddo
c
c Apply quality flags
c
      del=0
      fverb=1
      do k=1,nd
        write (*,*)'applying flags:',(flxtime(1,j,k),j=1,3)
        do iflx=1,nflx
          write (*,*)'... for flux:',flx(iflx)
c test flag dependences
          tfn=0
          do iv=1,nval
            do it=1,ntst
              tfn=tfn+1
              tfnam(tfn)=val(iv)//'_'//tst(it)
              tfval(tfn)=flag1(iv,it,k)
            enddo
            do it=1,npts
              tfn=tfn+1
              tfnam(tfn)=val(iv)//'_'//pts(it)
              tfval(tfn)=flag2(iv,it,k)
            enddo
          enddo
          call fapply (tfn,tfnam,tfval,frules(iflx),fverb,flag(iflx,k))
        enddo
c       run fapply only once verbosely
        if (fverb.gt.0) fverb=0
c flux flag interdependences
        flagtmp=flag(:,k)
        call flinter(verb,nflx,flx,trim(irules),flagtmp,flag(:,k))
c delete bad flux values
        if (flag(flt,k).ge.kill) then
          u_st(k) = nan
          u_st_err(k) = nan
          del(flt)=del(flt)+1
        endif
        if (flag(flh,k).ge.kill) then
          H0(k) = nan
          H0_err(k) = nan
          del(flh)=del(flh)+1
        endif
        if (flag(fle,k).ge.kill) then
          E0(k) = nan
          E0_err(k) = nan
          del(fle)=del(fle)+1
        endif
        if (flag(flc,k).ge.kill) then
          C0(k) = nan
          C0_err(k) = nan
          Cn(k) = nan
          Cn_err(k) = nan
          del(flc)=del(flc)+1
        endif
      enddo
c
c wite flags to flags file
c
      open(ff2fid,file=trim(opath)//'/'//trim(ff2name),status="replace")
      if (nsrc.le.1) then
        srcstr =""
      else
        write (srcstr,'(''src'',i2.2,999(x,''src'',i2.2))')(i,i=1,nsrc)
      endif
      write (ff2fid,'(999(x,a))') 'doy1 h1 m1 doy2 h2 m2',
     &      ((val(iv)//'_'//pts(ipts),iv=1,nval),ipts=1,npts),
     &      (q2n(iq2),iq2=1,nq2),
     &      trim(srcstr)
      if (nsrc.le.1) then
           write (fmt,'(a,i3.3,a,i3.3,a,i3.3,a)')
     &       '(2(i3.3,x,i2.2,x,i2.2,x),'
     &       ,nval*npts,'(x,i1),'
     &       ,nq2,'(x,g11.4))'
      else
           write (fmt,'(a,i3.3,a,i3.3,a,i3.3,a)')
     &       '(2(i3.3,x,i2.2,x,i2.2,x),'
     &       ,nval*npts,'(x,i1),'
     &       ,nq2,'(x,g11.4)'
     &       ,nsrc,'(x,g11.4))'
      endif
      do k=1,nd
        if (nsrc.le.1) then
          write(ff2fid,fmt)
     &       (flxtime(1,i,k),i=1,3),
     &       (flxtime(2,i,k),i=1,3),
     &       ((flag2(iv,ipts,k),iv=1,nval),ipts=1,npts),
     &       (qm2(iq2,k),iq2=1,nq2)
        else
          write(ff2fid,fmt)
     &       (flxtime(1,i,k),i=1,3),
     &       (flxtime(2,i,k),i=1,3),
     &       ((flag2(iv,ipts,k),iv=1,nval),ipts=1,npts),
     &       (qm2(iq2,k),iq2=1,nq2),
     &       (in(i,k),i=1,nsrc)
        endif
      enddo
      close(ff2fid)
c
c wite output data
c
      iostat=0
      filnam=trim(opath)//'/'//trim(outname)
      open(outfid,file=trim(filnam),status="replace")
         fmt='(2(I3,1X,2(I2,1X)),'//
     &       '4(3(G15.5:,1X)),'//
     &       '13(2(G15.5:,1X)))'
      write (outfid,'(a)')
     &  '# EC-FRAME version '//version//
     &  'generated '//timestr(time8())
      write (outfid,'(a)')
     &  'DOY Hr Mn '//
     &  'DOY Hr Mn     '//
     &  'UStar_qc        dUStar_qc       '//
     &  'UStar_flag      '//
     &  'H_qc            dH_qc           '//
     &  'H_flag          '//
     &  'LvE_qc          dLvE_qc         '//
     &  'LvE_flag        '//
     &  'FCO2_qc         dFCO2           '//
     &  'FCO2_flag       '//
     &  'FmolCO2_qc      dFmolCO2        '//
     &  'Dir             Mean(vectorU)   '//
     &  'Thetason        Mean(q)         '//
     &  'CO2Mixr         dCO2Mixr        '//
     &  'rho             LStar           '//
     &  'FPTarget        '//
     &  'pres            '
      write (outfid,'(a)')
     &  '-   -  -  '//
     &  '-   -  -      '//
     &  '[m/s]           [m/s]           '//
     &  '[index]         '//
     &  '[W/m^2]         [W/m^2]         '//
     &  '[index]         '//
     &  '[W/m^2]         [W/m^2]         '//
     &  '[index]         '//
     &  '[kg/m^2]        [kg/m^2]        '//
     &  '[index]         '//
     &  '[umol/m^2]      [umol/m^2]      '//
     &  '[deg]           [m/s]           '//
     &  '[K]             [kg/kg]         '//
     &  '[umol/mol]      [umol/mol]      '//
     &  '[kg/m^3]        [m]             '//
     &  '[percent]       '//
     &  '[hPa]           '
      do k=1,nd
        outval=(/
     &       u_st(k),u_st_err(k),
     &       real(flag(flt,k)),
     &       H0(k),H0_err(k),
     &       real(flag(flh,k)),
     &       E0(k),E0_err(k),
     &       real(flag(fle,k)),
     &       C0(k),C0_err(k),
     &       real(flag(flc,k)),
     &       Cn(k),Cn_err(k),
     &       dd(k),ff(k),
     &       Theta(k),q(k),
     &       molco2(k),molco2_err(k),
     &       rho(k),L_st(k),
     &       in(1,k)*100.,
     &       pp(k)/100.
     &    /)
        do i=1,23
          if (isnan(outval(i))) outval(i)=DUMMY
        enddo
        write(outfid,fmt)
     &       (flxtime(1,i,k),i=1,3),
     &       (flxtime(2,i,k),i=1,3),
     &       outval(1:noutval)
      enddo
      close(outfid)
c     statistics
      do iflx=1,nflx
        write (*,*)'flux '//flx(iflx)//
     &          ' eliminated:',100.*real(del(iflx))/real(nd),'%'
      enddo
c     look at the clock
      write (*,*)'finished at ',Ctime(int(time8()))


c----------------------------------------------------------------------
      contains
c----------------------------------------------------------------------


c----------------------------------------------------------------------
c Integral Turbulence Characteristics:   Universal Funtions
c
      real function itc_u(zeta,ust,f)
c Combined Thomas (2001) & Foken (1997), as in TK3
      real , intent(in) :: zeta,ust,f
      real :: res
      real :: zplus=1.0
      if (zeta.lt.-0.2) then
        res=4.15*(-zeta)**(1./8.)
      elseif (zeta.lt.0.4) then
        res=0.44*log(zplus*f/ust)+6.3
      else
        res=2.7
      endif
      itc_u=res
      end function

c       real function itc_u(zeta,ust,f)
c c Thomas & Foken (2002)
c       real , intent(in) :: zeta,ust,f
c       real :: res
c       real :: zplus=1.0
c       if (zeta.lt.-3.0) then
c         res=nan
c       elseif (zeta.lt.-0.2) then
c         res=4.15*(-zeta)**(1./8.)
c       elseif (zeta.lt.0.4) then
c         res=0.44*log(zplus*f/ust)+6.3
c       else
c         res=nan
c       endif
c       itc_u=res
c       end function

c       real function itc_u(zeta)
c c Foken & Wichura (1996), refered to as Foken (1991) but
c c NOT in Foken (1991)
c       real , intent(in) :: zeta
c       real :: res
c       if (zeta.lt.-1.) then
c         res=2.83*(-zeta)**(1./6.)
c       elseif (zeta.lt.-0.0625) then
c         res=2.83*(-zeta)**(1./8.)
c       elseif  (zeta.lt.0.) then
c         res=1.99
c       else
c         res=nan
c       endif
c       itc_u=res
c       end function


      real function itc_w(zeta,ust,f)
c Combined Thomas (2001) & Foken (1997), as in TK3
      real , intent(in) :: zeta,ust,f
      real :: res
      real :: zplus=1.0
      if (zeta.lt.-0.2) then
        res=2.0*(-zeta)**(1./8.)
      elseif (zeta.lt.0.4) then
        res=0.21*log(zplus*f/ust)+3.1
      else
        res=1.3
      endif
      itc_w=res
      end function

c       real function itc_w(zeta,ust,f)
c c Thomas & Foken (2002)
c       real , intent(in) :: zeta,ust,f
c       real :: res
c       real :: zplus=1.0
c       if (zeta.lt.-3.0) then
c         res=nan
c       elseif (zeta.lt.-0.2) then
c         res=1.30*(1.-2.*zeta)**(1./3.)
c       elseif (zeta.lt.0.4) then
c         res=0.21*log(zplus*f/ust)+3.1
c       else
c         res=nan
c       endif
c       itc_w=res
c       end function

c       real function itc_w(zeta)
c c Foken (1991)
c c Foken & Wichura (1996), Table 4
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

      real function itc_t(zeta)
c Thomas & Foken (2002)
c also as in TK3
      real , intent(in) :: zeta
      real :: res
      if (zeta.lt.-1.) then
        res=1.00*abs(zeta)**(-1./3.)
      elseif (zeta.lt.-0.0625) then
        res=1.00*abs(zeta)**(-1./4.)
      elseif (zeta.lt.0.02) then
        res=0.50*abs(zeta)**(-1./2.)
      else
        res=1.40*abs(zeta)**(-1./4.)
      endif
      itc_t=res
      end function

c       real function itc_t(zeta)
c c Foken (1991)
c c Foken & Wichura (1996) Table 4
c       real , intent(in) :: zeta
c       real :: res
c       if (zeta.lt.-1.) then
c         res=1.00*(-zeta)**(-1./3.)
c       elseif (zeta.lt.-0.0625) then
c         res=1.00*(-zeta)**(-1./4.)
c       elseif (zeta.lt.0.) then
c         res=0.50*(-zeta)**(-1./2.)
c       endif
c       itc_t=res
c       end function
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
      subroutine postconfig(qccfile,path,prefix)
      implicit none
c
c get config values for quality checks
c
      character(len=*) :: qccfile,path,prefix
      character (len=1024) :: istr
      character (len=1024) :: iline,filename
      character (len=32) :: token
      integer :: i,iostat,ival,iflx
      real :: value
      logical:: file
c
c first set defaults
c
c inst. position
c     set in main configutation file, if needed
c i. mean vertical wind
      wlimit1=0.1
      wlimit2=0.15
c ii. integr. turb. characteristics after Foken & Wichura
      itclim1=0.3
      itclim2=1.0
      itchmin=10.
c iii. excluded sector wind direction
c     no default
c iv. footprint model after Kormann & Meixner
c      z_m=36.
c      d_0=24.
      minfoot=0.70
c iv. exessive error
      Herrmin=15.
      Herrfac=0.3
      Eerrmin=15.
      Eerrfac=0.3
      Cerrmin=6.5E-8
      Cerrfac=0.3
      terrmin=0.05
      terrfac=0.12
c flux-flag dependecies
      frutmp(flt)='ux__lim uy__lim uz__lim '//
     &            'ux__srvh2 uy__srvh2 uz__srvh2 '//
     &            'ux__fws uy__fws '//
     &            'uz__mnwi1 uz__mnwh2 '//
     &            'ux__exs '//
     &            'ux__itc uz__itc'
      frutmp(flh)='ts__lim uz__lim '//
     &            'ts__srvh2 uz__srvh2 '//
     &            'ts__fws '//
     &            'uz__mnwi1 uz__mnwh2 '//
     &            'ux__exs '//
     &            'uz__itc'
      frutmp(fle)='h2o_lim uz__lim '//
     &            'h2o_srvh2 uz__srvh2 '//
     &            'h2o_fws '//
     &            'uz__mnwi1 uz__mnwh2 '//
     &            'ux__exs '//
     &            'uz__itc'
      frutmp(flc)='co2_lim uz__lim '//
     &            'co2_srvh2 uz__srvh2 '//
     &            'co2_fws '//
     &            'uz__mnwi1 uz__mnwh2 '//
     &            'ux__exs '//
     &            'uz__itc'
c flux-flag interdependecies
      irutmp='h_0ie_0 fc2ie_0'
c
c then read configuartion file if present
c
c decide to read separate file of command buffer
      if (trim(qccfile).ne.'-') then
        file=.true.
      else
        file=.false.
      endif
!       write (*,*)'#',qccfile,'#',path,'#',prefix,'#',file
c open file if needed
      if (file) then
        filename=trim(path)//'/'//trim(qccfile)
        open (qccfid,file=qccfile,status='old',iostat=iostat)
c if found use file else use defaults
        if (iostat.eq.0) then
          write (*,*)'using qc configuration file ',trim(qccfile)
        else
          write (*,*)'ERROR: failed to open qc configuration file: '
     &           ,trim(qccfile)
          stop
        endif
      else
        write (*,*)'reading qc configuration from command buffer'
      endif
c loop declarations
      iostat=0
      iconf=1
      do while (iostat.eq.0)
        token=''
        value=nan
        if (file) then
c get one declaration from file
          read (qccfid,'(a)',iostat=iostat) iline
c ignore comment lines and EOF
          if (iostat.eq.0.and.index(iline,'#').ne.1) then
c strip appended comments
            if (index(iline,'#').gt.1) then
              iline=iline(1:index(iline,'#')-1)
            endif
c           strip leading blanks
            do while (iline(1:1).eq.' '.and.len_trim(iline).gt.1)
              iline=iline(2:len_trim(iline))
            enddo
c           cut remaning string at first space
            if (len_trim(iline).gt.0
     &         .and. index(iline,' ').lt.len_trim(iline)) then
!               write (*,*)trim(iline)
              token=iline(1:(index(iline,' ')-1))
              istr=iline((index(iline,' ')+1):len_trim(iline))
              iotmp=0
              read(istr,*,iostat=iotmp) value
            else
              iotmp=2
              token=trim(iline)
            endif
          else
            iotmp=1
            token=""
          endif
        else
c get one declaration from command buffer
          token=upcase(trim(conftok(iconf)))
          istr=trim(confval(iconf))
          read(confval(iconf),*,iostat=iotmp) value
          if (index(token,trim(upcase(prefix))).ne.1) then
            token=''
            iotmp=1
          else
            token=token(len_trim(prefix)+1:)
          endif
        endif
        if (iotmp.ne.0) then
          value=nan
          ival=0
        else
          ival=nint(value)
        endif
c ignore others
        if (token.eq.'') then
c i. mean vertical wind
        else if (trim(token).eq.upcase('wlimit1')) then
                wlimit1=value
        else if (trim(token).eq.upcase('wlimit2')) then
                wlimit2=value
c ii. integr. turb. characteristics after Foken & Wichura
        else if (trim(token).eq.upcase('itclim1')) then
                itclim1=value
        else if (trim(token).eq.upcase('itclim2')) then
                itclim2=value
        else if (trim(token).eq.upcase('itchmin')) then
                itchmin=value
c iii. excluded sector wind direction
c     set in main configutation file, if needed
c iv. footprint model after Kormann & Meixner
c      z_m=36.
c      d_0=24.
        else if (trim(token).eq.upcase('minfoot')) then
                minfoot=value
c iv. exessive error
        else if (trim(token).eq.upcase('terrmin')) then
                terrmin=value
        else if (trim(token).eq.upcase('terrfac')) then
                terrfac=value
        else if (trim(token).eq.upcase('herrmin')) then
                Herrmin=value
        else if (trim(token).eq.upcase('herrfac')) then
                Herrfac=value
        else if (trim(token).eq.upcase('eerrmin')) then
                Eerrmin=value
        else if (trim(token).eq.upcase('eerrfac')) then
                Eerrfac=value
        else if (trim(token).eq.upcase('cerrmin')) then
                Cerrmin=value
        else if (trim(token).eq.upcase('cerrfac')) then
                Cerrfac=value
c flux-flag dependecies
        else if (trim(token).eq.upcase('flagrule')) then
                line=adjustl(unquote(istr))
                iflx=-1
                do i=1,nflx
!                 write (*,*),flx(i),index(trim(line),flx(i))
                  if (index(line,flx(i)).eq.1) then
                    iflx=i
                  endif
                enddo
                if (iflx.gt.0) then
                  frutmp(iflx)=adjustl(line(4:))
                else
                  write (*,*) 'ERROR: no flux in flagrule:'//line
                endif
        else if (trim(token).eq.upcase('interrule')) then
                irutmp=adjustl(unquote(istr))
c flag kill value
        else if (trim(token).eq.upcase('kill')) then
                kill=nint(value)
        else
          if(verb.gt.0)
     &      write(*,*) 'WARNING: unkown config value: ',token
        endif
        iconf=iconf+1
        if (.not.file.and.iconf.gt.nconf) then
          iostat=-2
        endif
      enddo
      if (file) then
        close(qccfid)
      endif
      if(verb.gt.0)
     &   write(*,*)'done reading qc configuration values:',iconf-1
c
c skip flux-flag dependecies if user settings are found
      do iflx=1,nflx
        if (len_trim(frules(iflx)).eq.0) then
          if(verb.gt.0)
     &      write(*,*)'use flagrules from qc configuration for '//
     &      flx(iflx)
          frules(iflx)=frutmp(iflx)
        else
          if(verb.gt.0)
     &      write(*,*)'use flagrules from command line for '//
     &      flx(iflx)
        endif
      enddo
      if (len_trim(irules).eq.0) then
        if (verb.gt.0)
     &     write(*,*) 'use interrules from qc configuration'
        irules=irutmp
      else
        if(verb.gt.0) write(*,*) 'use interrules from command line'
      endif
      close(29)
      end subroutine
c----------------------------------------------------------------------
      subroutine fapply(nf,fnam,fval,rstr,verb,outf)
      integer nf,fval(nf),verb,outf
      integer i,j,ll,thr
      character(len=7) fnam(nf)
      character(len=1) action
      character(len=*) rstr
      character(len=2048) str
      str=rstr ! dereference
      outf=0
      do while (len_trim(str).gt.0)
        str=adjustl(str)
        if (verb.gt.1) write (*,*)'#'//trim(str)//'#'
        do
          if (str(1:1).eq." ".or.len_trim(str).eq.0) exit
          i=-1
          do j=1,nf
            if (str(1:7).eq.fnam(j)) i=j
          enddo
          if (i.eq.-1) then
            write (*,*) 'ERROR: unknown condition in flagrules'
            stop
          else
          endif
          ll=index(str," ")
          if (ll.eq.8) then
            action='u'
            thr=0
          elseif (ll.eq.10) then
            action=str(8:8)
            read (str(9:9),'(i1)') thr
          else
            action='q'
            thr=0
          endif
          if (verb.gt.0) then
           write (*,*)'fapply cond ',fnam(i),' action ',action
     &               ,' thr ',thr
          endif
          select case (action)
          case ('u')
            outf=max(outf,fval(i))
            if (fval(i).gt.0) then
              write (*,*)'... fapply uses      ',fnam(i),'=',fval(i)
            endif
          case ('i')
            if (fval(i).ge.thr) then
              outf=min(2,outf+1)
              write (*,*)'... fapply increase  ',fnam(i),'=',fval(i)
            endif
          case ('s')
            if (fval(i).ge.thr) then
              outf=1
              write (*,*)'... fapply soft flag ',fnam(i),'=',fval(i)
            endif
          case ('h')
            if (fval(i).ge.thr) then
              outf=2
              write (*,*)'... fapply hard flag ',fnam(i),'=',fval(i)
            endif
          case default
            write (*,*) 'ERROR: unknown action in fapply'
            stop
          end select
          str=adjustl(str(ll:))
        enddo
      enddo
      end subroutine
c----------------------------------------------------------------------
      subroutine flinter(verb,nf,ff,rstr,inpf,outf)
      integer verb,nf,inpf(nf),outf(nf)
      integer i,j,o
      character(len=3) ff(nf)
      character(len=1) r
      character(len=*) rstr
      character(len=2048) str
      logical yes
      outf=inpf
      str=rstr
      do while (len_trim(str).gt.0)
        str=adjustl(str)
!         write (*,*)'#'//trim(str)//'#'
        o=-1
        do j=1,nf
          if (str(1:3).eq.ff(j)) o=j
        enddo
        if (o.eq.-1) then
          write (0,*) 'ERROR: unknown target flux in FluxInter rules'
          stop
        else
!           write (*,*)'FluxInter target',ff(o)
        endif
        r=str(4:4)
        str=str(5:)
        if (str(1:1).eq." ") then
          write (0,*) 'ERROR: missing condition in FluxInter rules'
          stop
        endif
        yes=.true.
        do
          if (str(1:1).eq." ".or.len_trim(str).eq.0) exit
          i=-1
          do j=1,nf
            if (str(1:3).eq.ff(j)) i=j
          enddo
          if (i.eq.-1) then
            write (0,*) 'ERROR: unknown condition in FluxInter rules'
            stop
          else
!             write (*,*)'FluxInter condition',ff(i)
          endif
          if (inpf(i).ge.2.and.yes) then
            yes=.true.
!             write (*,*)'                   ... yes'
          else
            yes=.false.
!             write (*,*)'                   ... no'
          endif
          str=str(4:)
        enddo
        if (yes) then
          select case (r)
          case ('d')
            outf(o)=2
            if (verb.gt.0)
     &         write (*,*) '... FluxInter mark bad ',ff(o)
          case ('i')
            outf(o)=min(2,outf(o)+1)
            if (verb.gt.0)
     &         write (*,*) '... FluxInter increase ',ff(o)
          case default
            if (verb.gt.0)
     &         write (0,*) 'ERROR: unknown action in FluxInter rules'
            stop
          end select
        endif
      enddo
      end subroutine
c----------------------------------------------------------------------
      end program ec_post
