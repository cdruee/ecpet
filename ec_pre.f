c**********************************************************************
c $Id: ec_pre.f,v 1.164 2014/01/21 17:22:42 clemens Exp $
c**********************************************************************
      program ec_pre
c
c TODO List
c
c      comment declarations

      use ec_common
      use ec_nan
      use ec_datetime
      use ec_qcvm
      use ec_qcext
      use netcdf

      implicit none

      integer :: verb=1

c general array sizes
!!      integer,parameter :: mxrec=720000
      integer :: mxrec=720000
!!      integer,parameter :: mxif=512
!!      integer,parameter :: mxint=20000
!!      integer,parameter :: mxf=128

c variables
      double precision, allocatable :: clock(:)
      integer*8 :: timi,timf,time
     &          ,invtime(2)
      integer*8,allocatable ::
     &           iftime(:,:)
     &          ,istime(:,:)
     &          ,ectime(:)
      integer :: i,j,n,ii,ic,ptr,iv,it
     &          ,dimid
     &          ,despike
     &          ,fwsub
     &          ,iarg
     &          ,ilin
     &          ,ifil
     &          ,isil
     &          ,intv
     &          ,avi
     &          ,clid
     &          ,col_f(9)=-1
     &          ,col_s(3)=-1
     &          ,csatmask,irgamask
     &          ,flag(nval,ntst)
     &          ,i1,i2
     &          ,iostat
     &          ,iotmp
     &          ,ntc,nrh,npp
     &          ,iconf
     &          ,nbuf
     &          ,invarr(7,2)
     &          ,iof,icol
     &          ,L1,L2,Lf
     &          ,mader
     &          ,narg
     &          ,ncid
     &          ,tmparr(7)
     &          ,nif,nis,nof
     &          ,ninv
     &          ,ofidx
     &          ,nodat
     &          ,spfill
     &          ,spco
     &          ,status
     &          ,varid(12)
     &          ,widampres,widdropout,wid
      integer, allocatable ::
     &           ifidx(:)
     &          ,isidx(:)
     &          ,csat(:),irga(:)
     &          ,irec(:)
      real ::    agc,agclimit
     &          ,bettol,betdet
     &          ,chr_u,chr_w,chr_t,chrh2o,chrco2,chrcr
     &          ,cotlimit
     &          ,dt
     &          ,est,e
     &          ,freq
     &          ,fwlim1,fwlim2
     &          ,limrrfl,limrrfh,limrtcl,limrtch,limrppl,limrpph
     &          ,limu,limw,limtl,limth,limql,limqh,limcl,limch
     &          ,madth,madcr
     &          ,mrate(nval)
     &          ,maxcon1,maxcon2
     &          ,minred,maxrn
     &          ,maxskew(2),maxkurt(2),minkurt(2)
     &          ,msurv1,msurv2
     &          ,mxem
     &          ,outnan
     &          ,partmp(4)
     &          ,pp,rh,tc
     &          ,posson(3),poshyg(3),posco2(3)
     &          ,qm(nval,nqm)
     &          ,spth,spin,spcr
     &          ,surv
     &          ,uyaw,xyaw
     &          ,value
     &          ,vstlim
     &          ,ftmin1,ftmin2
      real, allocatable ::
     &           ec(:,:)
     &          ,s_pp(:),s_qf(:),s_tc(:)
     &          ,nctime(:,:)
     &          ,tmpec(:)
      logical    any_set
     &          ,bad_remove
     &          ,bad_interpol
     &          ,flag_camp_ex
     &          ,flag_camp_none
     &          ,disable(ntst)
     &          ,isif
     &          ,isis
     &          ,lwrh,lwtc,lwpp
     &          ,ncout
     &          ,flag_irga_est
     &          ,flag_irga_none
     &          ,toaout
     &          ,openfile
     &          ,ofnew
      logical, allocatable ::
     &           srt(:)
      character(len=22):: cverb,dati,datf,datstr
      character(len=32):: varnamf(9),varnams(3),token,timevar(4)
      character(len=32):: varunit(9),timeunit(4)
      character(len=255):: fmt
      character(len=512),allocatable:: ifname(:)
      character(len=512),allocatable:: isname(:)
      character(len=512),allocatable:: ofname(:),ofcopy(:)
      character(len=512):: oftmp,ofini,flgname,intname
      character(len=512):: string
      character(len=512):: sonname,coupname,hygname,co2name
      character(len=512):: qcconf,ecconf,fcconf,scconf
      character(len=512):: prefs(8),files(8)
      character(len=512):: ipath,dpath,ppath,opath
      character(len=1024):: line,tail,outstr
c
c
c say hello
c
      write (*,*)
      write (*,*) 'EC_PRE: EC-Pack preprocessing, Version '//version
      write (*,*) '(c) 2011 '//
     &            'Clemens Druee, Umweltmeteorologie, Uni Trier'
      write (*,*)
      narg=iargc()
      if (narg.eq.0) then
        write (*,*) 'usage: ec_pre '//
     &              '[-v <verbosity level [1]>] '//
     &              '[-b <begin processing timestamp>] '//
     &              '[-e <end processing timestamp>] '//
     &              '[-a <averaging interval>] '//
     &              '[-o <output directory>] '//
     &              '[-s <slow data input files> ]'//
     &              '[-f <fast data input files> ]'//
     &              ' < <ec-pack main config file>'
        write (*,*) 'command line arguments override settings in '//
     &              'ec-pack main config file'
        write (*,*) 'timestamp format: yyyy/mm/dd-hh:mm:ss.ss'
      else
        do iarg=1,narg
          call getarg(iarg,line)
          if (index(line,'-v').eq.1) then
            call getarg(iarg+1,cverb)
            read(cverb,*,iostat=iostat) verb
            exit
          endif
        enddo
      endif
c     look at the clock
      if(verb>0)print *,'started at ',Ctime(int(time8()))
c
c default settings
c
      data varunit /'m/s','m/s','m/s','mg/m^3','g/m^3','C','kPa'
     &             ,'-','-'/
      data varnamf /'Ux','Uy','Uz','co2','h2o','Ts','press'
     &             ,'diag_csat','diag_irga'/
      data varnams /'BP_mbar','RH','AirTC'/
      data varunit /'m/s','m/s','m/s','mg/m^3','g/m^3','C','kPa'
     &             ,'-','-'/
      data timevar /'year','doy','hour_min','sec'/
      data timeunit /'-','-','-','-'/

c          "yyyy/mm/dd-hh:mm:ss.ss"
      dati='1970/01/01'
      datf='1970/01/01'
      avi=1800
      ipath=''
      dpath='tmp'
      opath='out'
      ppath='ec-flux-conf'
      ofini='ts_despiked'
      intname='inter-ec.dat'
      flgname='flags1-ec.dat'
      ecconf='-'
      qcconf='-'
      sonname='-'
      coupname='-'
      hygname='-'
      co2name='-'
      fcconf='-'
      scconf='-'
      ncout=.true.
      toaout=.false.
      disable=.false.
      despike=spk
      flag_camp_ex=.false.
      flag_camp_none=.false.
      flag_irga_est=.false.
      flag_irga_none=.false.
      bad_remove=.true.
      bad_interpol=.true.
      xyaw=0.
      nif=0
      nis=0
c
c read stdin (ec-pack main config file syntax)
c
      write (*,*) 'read main configuration'
      call conf2buf(cfgfid) ! => nconf,conftok,confval
      write (*,*) '... done'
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
          write (*,*) 'output path        :',trim(opath)
        else if (trim(token).eq.upcase('DatDir')) then
          dpath=unquote(string)
          if (dpath(len_trim(dpath):len_trim(dpath)).eq.'/') then
            dpath=dpath(1:len_trim(dpath)-1)
          endif
          write (*,*) 'intermd.data path:',trim(dpath)
        else if (trim(token).eq.upcase('Parmdir')) then
          ppath=unquote(string)
          if (ppath(len_trim(ppath):len_trim(ppath)).eq.'/') then
            ppath=ppath(1:len_trim(ppath)-1)
          endif
          write (*,*) 'param. path        :',trim(ppath)
        else if (trim(token).eq.upcase('ParmName')) then
          ecconf=unquote(string)
          write (*,*) 'ECPACK param  file :',trim(ecconf)
        else if (trim(token).eq.upcase('InterName')) then
          intname=unquote(string)
          write (*,*) 'interval file      :',trim(intname)
        else if (trim(token).eq.upcase('FlagsNamePre')) then
          flgname=unquote(string)
          write (*,*) 'preproc. flags file:',trim(flgname)
        else if (trim(token).eq.upcase('SonName')) then
          sonname=unquote(string)
          write (*,*) 'sonic      calibration  :',trim(sonname)
        else if (trim(token).eq.upcase('CoupName')) then
          coupname=unquote(string)
          write (*,*) 'thcouple.  calibration  :',trim(coupname)
        else if (trim(token).eq.upcase('HygName')) then
          hygname=unquote(string)
          write (*,*) 'hygrometer calibration  :',trim(hygname)
        else if (trim(token).eq.upcase('CO2Name')) then
          co2name=unquote(string)
          write (*,*) 'co2 probe  calibration  :',trim(co2name)
c variable names
        else if (trim(token).eq.upcase('U_var')) then
          varnamf(ux)=trim(unquote(string))
        else if (trim(token).eq.upcase('V_var')) then
          varnamf(uy)=trim(unquote(string))
        else if (trim(token).eq.upcase('W_var')) then
          varnamf(uz)=trim(unquote(string))
        else if (trim(token).eq.upcase('CO2_var')) then
          varnamf(co2)=trim(unquote(string))
        else if (trim(token).eq.upcase('Humidity_var')) then
          varnamf(h2o)=trim(unquote(string))
        else if (trim(token).eq.upcase('Tsonic_var')) then
          varnamf(ts)=trim(unquote(string))
        else if (trim(token).eq.upcase('diag_var')) then
          varnamf(diag_csat)=trim(unquote(string))
        else if (trim(token).eq.upcase('Doy_var')) then
          timevar(2)=trim(unquote(string))
        else if (trim(token).eq.upcase('Hourmin_var')) then
          timevar(3)=trim(unquote(string))
        else if (trim(token).eq.upcase('sec_var')) then
          timevar(4)=trim(unquote(string))
c data frequency
        else if (trim(token).eq.upcase('Par.FREQ')) then
          line=trim(unquote(string))
          read(line,*) freq
c extensions
        else if (trim(token).eq.upcase('RawDir')) then
          ipath=unquote(string)
          if (ipath(len_trim(ipath):len_trim(ipath)).eq.'/') then
            ipath=ipath(1:len_trim(ipath)-1)
          endif
          write (*,*) 'input path         :',trim(ipath)
        else if (trim(token).eq.upcase('RawFastData')) then
          line=unquote(string)
c         two passes 0=count names; 1= read names
          do ii=0,1
            if (ii.eq.1) allocate(ifname(nif))
            tail=line
            nif=0
            i=0
            do while (i.lt.len_trim(tail))
              if (index(trim(tail),' ').eq.1) then
                i=i+1
              else
                nif=nif+1
                j=index(trim(tail),' ')
                if (j.gt.0) then
                  i=j-1
                else
                  i=len_trim(tail)
                endif
                if(ii.eq.1) ifname(nif)=tail(1:i)
                if (i.lt.len_trim(tail)) then
                  tail=tail(i+1:)
                else
                  tail=''
                endif
              endif
            enddo
          enddo
        else if (trim(token).eq.upcase('RawFastFormat')) then
          fcconf=unquote(string)
        else if (trim(token).eq.upcase('RawSlowData')) then
          line=unquote(string)
c         two passes 0=count names; 1= read names
          do ii=0,1
            if (ii.eq.1) allocate(isname(nis))
            tail=line
            nis=0
            i=0
            do while (i.lt.len_trim(tail))
              if (index(trim(tail),' ').eq.1) then
                i=i+1
              else
                nis=nis+1
                j=index(trim(tail),' ')
                if (j.gt.0) then
                  i=j-1
                else
                  i=len_trim(tail)
                endif
                if(ii.eq.1) isname(nis)=tail(1:i)
                if (i.lt.len_trim(tail)) then
                  tail=tail(i+1:)
                else
                  tail=''
                endif
              endif
            enddo
          enddo
c         read file names
          allocate(isname(nis))
          tail=line
          i=0
          do while (i.lt.len_trim(tail))
            if (index(trim(tail),' ').eq.1) then
              i=i+1
            else
              nis=nis+1
              j=index(trim(tail),' ')
              if (j.gt.0) then
                i=j-1
              else
                i=len_trim(tail)
              endif
              isname(nis)=tail(1:i)
              if (i.lt.len_trim(tail)) then
                tail=tail(i+1:)
              else
                tail=''
              endif
            endif
          enddo
        else if (trim(token).eq.upcase('RawSlowFormat')) then
          scconf=unquote(string)
        else if (trim(token).eq.upcase('Press_var')) then
          varnamf(pres)=trim(unquote(string))
        else if (trim(token).eq.upcase('agc_var')) then
          varnamf(diag_irga)=trim(unquote(string))
        else if (trim(token).eq.upcase('Press_ref')) then
          varnams(spp)=trim(unquote(string))
        else if (trim(token).eq.upcase('RelHum_ref')) then
          varnams(srh)=trim(unquote(string))
        else if (trim(token).eq.upcase('Temp_ref')) then
          varnams(stc)=trim(unquote(string))
        else if (trim(token).eq.upcase('DateBegin')) then
          dati=unquote(string)
        else if (trim(token).eq.upcase('DateEnd')) then
          datf=unquote(string)
        else if (trim(token).eq.upcase('AvgInterval')) then
          line=unquote(string)
          read (line(1:len_trim(line)),*) avi
        else if (trim(token).eq.upcase('QCConf')) then
          qcconf=unquote(string)
        else if (trim(token).eq.upcase('PreOutFormat')) then
          ncout=.false.
          toaout=.false.
          if (index(unquote(string),'NetCDF').gt.0) then
            ncout=.true.
            write (*,*) 'selected despiked output format: NetCDF'
          endif
          if (index(unquote(string),'TOA5').gt.0) then
            toaout=.true.
            write (*,*) 'selected despiked output format: TOA5'
          endif
          if (.not.ncout.and..not.toaout) then
            write (*,*) 'selected despiked output format: (none)'
          endif
        else if (trim(token).eq.upcase('Despiking')) then
          if (index(unquote(string),'spk').gt.0) then
            despike=spk
          else if (index(unquote(string),'chr').gt.0) then
            despike=chr
          else if (index(unquote(string),'mad').gt.0) then
            despike=mad
          else
            despike=0
          endif
          if (despike.ne.0) then
            write (*,*) 'selected test for despiking :'//tst(despike)
          else
            write (*,*) 'selected test for despiking : (no despiking)'
          endif
        else if (trim(token).eq.upcase('QCdisable')) then
          do i=1,ntst
            if (index(trim(string),tst(i)).gt.0) then
              disable(i)=.true.
              write (*,*) 'disabled qc test '//tst(i)
            endif
          enddo
        else if (trim(token).eq.upcase('Qflags')) then
          if (index(unquote(string),'noirga').gt.0) then
            flag_irga_est=.true.
            write (*,*) 'simulate missing IRGA diag word'
          endif
          if (index(unquote(string),'Campbell').gt.0) then
            flag_camp_ex=.true.
            write (*,*) 'expect CSAT diag to be scrambled by Campbell'
          endif
        endif
      enddo
c
c ckeck consistency (old-style cfg files OR prefix assignenments)
c
      prefs = (/ sonprefix,coupprefix,hygprefix
     &          ,co2prefix,parprefix,qc_prefix,sccprefix,fccprefix /)
      files = (/ sonname,coupname,hygname
     &          ,co2name,ecconf,qcconf,scconf,fcconf /)
c
      do i=1,size(prefs)
        any_set=.false.
        do iconf=1,nconf
          token=upcase(trim(conftok(iconf)))
          if (token(1:len_trim(prefs(i))).eq.upcase(prefs(i))) then
            any_set=.true.
          endif
          if (token(1:len_trim(prefs(i))).eq.upcase(prefs(i))
     &    .and.files(i).ne.'-') then
            write(*,*) 'ERROR: found both: old-style config file'
     &        ,trim(files(i)),' and assignments with prefix '
     &        ,trim(prefs(i))
            stop
          endif
        enddo
        if (.not.any_set.and.files(i).eq.'-') then
          if (i.eq.1.or.i.eq.2.or.i.eq.3.or.i.eq.4) then
            write(*,*) 'ERROR: no calibration information given ',
     &        '(prefix ',trim(prefs(i)),')'
            stop
          else if (i.eq.5) then
            write(*,*) 'ERROR: no ECPACK parameter given ',
     &        '(prefix ',trim(prefs(i)),')'
            stop
          else if (i.eq.6) then
            write(*,*) 'WARNING: no processing parameter given ',
     &        '(prefix ',trim(prefs(i)),') assuming builtin defaults'
          else if (i.eq.7) then
            write(*,*) 'ERROR: no slow-data input file format given ',
     &        '(prefix ',trim(prefs(i)),')'
            stop
          else if (i.eq.7) then
            write(*,*) 'ERROR: no fast-data input file format given ',
     &        '(prefix ',trim(prefs(i)),')'
            stop
          else
            write(*,*) 'ERROR: no information given ',
     &        'for prefix ',trim(prefs(i))
            stop
          endif
        endif
      enddo
c
c
c read command line arguments
c
      if (narg.gt.0) then
        isif=.false.
        isis=.false.
c
c read arguments
        do iarg=1,narg
         call getarg(iarg,line)
         if (index(line,'-').eq.1) then
           isif=.false.
           isis=.false.
           if (index(line,'a').eq.2) then
             call getarg(iarg+1,line)
             read (line,*) avi
           endif
           if (index(line,'b').eq.2) call getarg(iarg+1,dati)
           if (index(line,'e').eq.2) call getarg(iarg+1,datf)
           if (index(line,'f').eq.2) isif=.true.
           if (index(line,'o').eq.2) then
             call getarg(iarg+1,dpath)
             if (dpath(len_trim(dpath):len_trim(dpath)).eq.'/') then
               dpath=dpath(1:len_trim(dpath)-1)
             endif
             if(verb>0)write (*,*) 'intermd. data path: ',trim(dpath)
           endif
           if (index(line,'s').eq.2) isis=.true.
         else if (isif) then
           nif=nif+1
!!           ifname(nif)=trim(line)
         else if (isis) then
           nis=nis+1
!!           isname(nis)=trim(line)
         endif
        enddo
c
c allocate file-related arrays and read filenames
        allocate(ifname(1:nif))
        allocate(isname(1:nis))
        ifil=0
        isil=0
        do iarg=1,narg
         call getarg(iarg,line)
         if (index(line,'-').eq.1) then
           isif=.false.
           isis=.false.
           if (index(line,'f').eq.2) isif=.true.
           if (index(line,'s').eq.2) isis=.true.
         else if (isif) then
           ifil=ifil+1
           ifname(ifil)=trim(line)
         else if (isis) then
           isil=isil+1
           isname(isil)=trim(line)
         endif
        enddo
        if (ifil.ne.nif.or.isil.ne.nis) then
          write (*,*) 'ERROR: could not read all filenames'
     &                ,ifil,'<>',nif,' or ' ,isil,'<>',nis
        stop
        endif
        write (*,*) 'fast-data file in command line:',nif
        write (*,*) 'slow-data file in command line:',nis
      endif
c
c allocate fast-data arrays
c
      mxrec=int(real(avi)*freq)
      allocate(clock(mxrec))
      allocate(csat(mxrec))
      allocate(irga(mxrec))
      allocate(irec(mxrec))
      allocate(ectime(mxrec))
      allocate(ec(nval,mxrec))
      allocate(nctime(4,mxrec))
      allocate(tmpec(mxrec))
      write (*,*) 'data per averaging interval ',mxrec

c
c convert time strings and ajust to even interval boundaries
c
      if(verb>2)print *,dati
      timi=str2time(dati)
      if (mod(timi,avi*1000).gt.0) then
        timi=timi-mod(timi,avi*1000)+avi*1000
      endif
      if(verb>2)print *,datf
      timf=str2time(datf)
      timf=timf-mod(timf,avi*1000)
      if (timi.eq.timf) then
        write (*,*) 'processing data from (auto-detect interval)'
      else if (timi.gt.timf) then
        write (*,*) 'ERROR: begining time (',timestr(timi),
     &            ') is after ending time (',timestr(timf),')'
        stop
      else
        write (*,*) 'processing data from ',timestr(timi),
     &              ' to ',timestr(timf)
      endif
c
c adjust paths
c
      if (len_trim(dpath).eq.0) dpath='.'
      if (len_trim(opath).eq.0) opath='.'
      if (len_trim(ppath).eq.0) ppath='.'
      if (len_trim(ipath).eq.0) ipath='.'
      if (direxist(dpath,.true.).and.direxist(opath,.true.)) then
         write (*,*) 'output directories present:'
         write (*,*) '  '//trim(dpath)
         write (*,*) '  '//trim(opath)
      endif
c
c quality check configuartion
c
      call preconfig(trim(qcconf),trim(ppath),qc_prefix)
c
c allocate variables and construct full input file names
c
      allocate(ifidx(1:nif))
      allocate(iftime(nif,2))
      do ifil=1,nif
        ifname(ifil)=trim(ipath)//'/'//trim(ifname(ifil))
      enddo
      allocate(isidx(1:nis))
      allocate(istime(nis,2))
      do ifil=1,nis
        isname(ifil)=trim(ipath)//'/'//trim(isname(ifil))
      enddo
      allocate(srt(1:max(nis,nif)))
c
c get sensor positions from calfiles
c
      call getcalconfig(sonname,ppath,sonprefix,'QQX',posson(1))
      call getcalconfig(sonname,ppath,sonprefix,'QQY',posson(2))
      call getcalconfig(sonname,ppath,sonprefix,'QQZ',posson(3))
      write (*,'(a,3(x,f8.3))') 'anemometer position:',(posson(i),i=1,3)
      call getcalconfig(sonname,ppath,sonprefix,'QQYaw',uyaw)
      write (*,'(a,3(x,f8.3))') 'anemometer yaw angl:',uyaw
      call getcalconfig(hygname,ppath,hygprefix,'QQX',poshyg(1))
      call getcalconfig(hygname,ppath,hygprefix,'QQY',poshyg(2))
      call getcalconfig(hygname,ppath,hygprefix,'QQZ',poshyg(3))
      write (*,'(a,3(x,f8.3))') 'hygrometer position:',(poshyg(i),i=1,3)
      call getcalconfig(co2name,ppath,co2prefix,'QQX',posco2(1))
      call getcalconfig(co2name,ppath,co2prefix,'QQY',posco2(2))
      call getcalconfig(co2name,ppath,co2prefix,'QQZ',posco2(3))
      write (*,'(a,3(x,f8.3))') 'co2 sensor position:',(posco2(i),i=1,3)
c
c fast data column  configuartion
c
      call slow_columns(trim(scconf),trim(ppath),trim(sccprefix))
c
c fast data column  configuartion
c
      call fast_columns(trim(fcconf),trim(ppath),trim(fccprefix))
c
c check some configuration errors
c
      if (min(col_f(ux),col_f(uy),col_f(uz)).le.0) then
        write (0,*) 'ERROR: less than three columns specified for wind'
        stop
      endif
      if (col_f(co2).le.0) then
        write (0,*) 'WARNING: no column specified for CO2'
      endif
      if (col_f(h2o).le.0) then
        write (0,*) 'WARNING: no column specified for water vapor'
      endif
      if (col_f(ts).le.0) then
        write (0,*) 'WARNING: no column specified for T_sonic'
      endif
      if (col_f(diag_csat).le.0) then
        write (0,*) 'WARNING: no column specified for CSAT3 diganostics'
        flag_camp_none=.true.
      endif
      if (col_f(diag_irga).le.0) then
        write (0,*) 'WARNING: no column specified for irga diganostics'
        flag_irga_none=.true.
      endif
      if (col_s(spp).le.0.and.col_f(pres).le.0) then
        write (0,*) "ERROR: no pressure column specified at all"
        stop
      endif
c
c     scan slow data input files
c
      write (*,*) 'scanning slow data input files'
      istime=-1
      do ifil=1,nis
c       access file, reset pointers and read first header line
        open(insfid,file=isname(ifil),status='old',iostat=iostat)
        ilin=1
        j=1
        read (insfid,'(x,a4)',iostat=iostat) line
        if (iostat.eq.0.and.line(1:4).eq.'TOA5') then
          write (*,*) '  found file ',trim(file(isname(ifil)))
          do while (iostat.eq.0)
            read (insfid,'(a)',iostat=iostat) line
            if (iostat.eq.0) then
              ilin=ilin+1
              i1=index(line,'"')+1
              i2=index(line(i1:),'"')
              if (ilin.gt.4.and.i2-i1.ge.4) then
                datstr=line(i1:i2)
                time=str2time(datstr)
                if (j.eq.1) then
                  istime(ifil,1)=time
                 j=2
                else
                  istime(ifil,2)=time
                endif
              endif
            endif
          enddo
          write (*,*) '  ranges from ',timestr(istime(ifil,1)),
     &                ' to ',timestr(istime(ifil,2))
        else
          write (*,*) '  error opening ',trim(isname(ifil))
        endif
        close(insfid)
        call flush(6)
      enddo
c
c     scan fast data input files
c
      write (*,*) 'scanning fast data input files'
      iftime=-1
      do ifil=1,nif
        open(inffid,file=ifname(ifil),status='old',iostat=iostat)
        ilin=1
        j=1
        read (inffid,'(x,a4)',iostat=iostat) line
        if (iostat.eq.0.and.line.eq.'TOA5') then
          write (*,*) '  found file ',trim(file(ifname(ifil)))
          do while (iostat.eq.0)
            read (inffid,'(a)',iostat=iostat) line
            if (iostat.eq.0) then
              ilin=ilin+1
              i1=index(line,'"')+1
              i2=index(line(i1:),'"')
              if (ilin.gt.4.and.i2-i1.ge.4) then
                datstr=line(i1:i2)
                time=str2time(datstr)
                if (j.eq.1) then
                  iftime(ifil,1)=time
                 j=2
                else
                  iftime(ifil,2)=time
                endif
              endif
            endif
          enddo
          write (*,*) '  ranges from ',timestr(iftime(ifil,1)),
     &                ' to ',timestr(iftime(ifil,2))
        else
          write (*,*) '  error opening ',trim(ifname(ifil))
        endif
        close(inffid)
        call flush(6)
      enddo
c
c     sort slow data input files
c
      write (*,*) 'sorting slow data input files'
      srt=.true.
      do ifil=1,nis
        isidx(ifil)=minloc(istime(1:nis,1),1,srt(1:nis))
        srt(isidx(ifil))=.false.
      enddo
!       print *,isidx(1:nis)
      do ifil=1,nis-1
        if (istime(isidx(ifil),2).gt.istime(isidx(ifil+1),1)) then
          write (0,*) 'ERROR: files ovelap:',
     &                trim(file(isname(isidx(ifil)))),' and ',
     &                trim(file(isname(isidx(ifil+1))))
        endif
        if (istime(isidx(ifil+1),1)-istime(isidx(ifil),2).gt.600000)then
          write (0,*) 'warning: more than 10min gap between:',
     &                trim(file(isname(isidx(ifil)))),' and ',
     &                trim(file(isname(isidx(ifil+1))))
        endif
      enddo
c
c     sort fast data input files
c
      write (*,*) 'sorting fast data input files'
      srt=.true.
      do ifil=1,nif
        ifidx(ifil)=minloc(iftime(1:nif,1),1,srt(1:nif))
        srt(ifidx(ifil))=.false.
      enddo
      if (verb>4)print *,'ifidx:',ifidx(1:nif)
      do ifil=1,nif-1
        if (iftime(ifidx(ifil),2).gt.iftime(ifidx(ifil+1),1)) then
          write (0,*) 'ERROR: files ovelap:',
     &                trim(file(ifname(ifidx(ifil)))),' and ',
     &                trim(file(ifname(ifidx(ifil+1))))
        endif
        if (iftime(ifidx(ifil+1),1)-iftime(ifidx(ifil),2).gt.60000)then
          write (0,*) 'warning: more than 60s gap between:',
     &                trim(file(ifname(ifidx(ifil)))),' and ',
     &                trim(file(ifname(ifidx(ifil+1))))
        endif
      enddo
c
c     auto-detect processing time range
c
      if (dati.eq.datf) then
        timi=iftime(ifidx(1),1)
        dati=timestr(timi)
        timf=iftime(ifidx(nif),2)
        datf=timestr(timf)
        print *,'auto-detected time range to process:'
     &         ,dati,' to ',datf
       else
        print *,'auto-detection of time range declined'
        if(verb>1) write(*,*) 'time range to process:'
     &         ,dati,' to ',datf

      endif
      if(verb>0)write (*,*) 'averaging interval: ',avi,'s'
      if(verb>4)write(*,*)"timi-timf",timi,'-',timf
      ninv=int((timf-timi)/(1000_8*int8(avi)))
      if(verb>0)write (*,*) 'intervals to process: ',ninv
c
c     allocate slow-data arrays
c
      allocate (s_pp(1:ninv))
      allocate (s_qf(1:ninv))
      allocate (s_tc(1:ninv))
c
c     allocate estimated-size array for output-file names
c
      allocate (ofname(1+(ninv*avi)/86400))
c
c     process slow data
c
      print *,'processing slow data'
c     initialize
      ilin=0 ! line pointer
      ifil=1 ! file pointer
      intv=1 ! interval pointer
      invtime(1)=timi+(intv-1)*avi*1000
      invtime(2)=invtime(1)+avi*1000
      ofidx=0 ! current open file
      rh=0.; tc=0.; pp=0.
      nrh=0; ntc=0; npp=0
      lwrh=.true.;lwtc=.true.;lwpp=.true.
!     loop intervals
      if(verb>4)write(*,*)"ifil",ifil,"nis",nis,"intv",intv,"ninv",ninv
      do while (ifil.le.nis.and.intv.le.ninv)
        if (ifil.ne.ofidx) then
          inquire(insfid,opened=openfile)
          if (openfile) close(insfid)
          open(insfid,file=isname(isidx(ifil)),status='old'
     &        ,iostat=iostat)
          print *,'opened ',ifil,trim(file(isname(isidx(ifil))))
          ofidx=ifil
          ilin=0 ! line number
        endif
        read(insfid,'(a)',iostat=iostat) line
        ilin=ilin+1 ! advance line number
c       read time
        i1=index(line,'"')+1
        i2=index(line(i1:),'"')
        if (ilin.le.4.or.i2-i1.lt.4) then
          time=-999999999
        else
          datstr=line(i1:i2)
          time=str2time(datstr)
        endif
        if (iostat.ne.0) then
c         next file
          ifil=ifil+1 ! file pointer
        endif
        if ((iostat.eq.0.and.time.gt.invtime(2)).or.ifil.gt.nis) then
c         next interval reached or end of last file
c         calculate means or error if column is specified but no data
          if(verb>4)write(*,*)"nrr",nrh,"ntc",ntc,"npp",npp
          if (nrh.gt.0) then
            rh=rh/real(nrh)
          else
            if (col_s(srh).gt.0) then
              print *,timestr(invtime(2)),' no data (RelHum_col)'
            endif
            rh=nan
          endif
          if (ntc.gt.0) then
            tc=tc/real(ntc)
          else
            if (col_s(stc).gt.0) then
              print *,timestr(invtime(2)),' no data (Tref_col)'
            endif
            tc=nan
          endif
          if (npp.gt.0) then
            pp=pp/real(npp)
          else
            if (col_s(spp).gt.0) then
              print *,timestr(invtime(2)),' no data (Pref_col)'
            endif
            pp=nan
          endif
          s_tc(intv)=tc
          s_pp(intv)=pp*100.
          est=100.*6.112*exp(17.62*s_tc(intv)/(243.12 + s_tc(intv)))
          e=est*rh/100.
          s_qf(intv)=0.622*e/s_pp(intv)
          if(verb>4)write(*,*)intv,' s_pp=',s_pp(intv)," est=",est
     &                       ," e=",e," s_qf=",s_qf(intv)
c         increase counters and reset temp variables
          intv=intv+1 ! interval pointer
          invtime(1)=timi+int8((intv-1)*avi)*int8(1000)
          invtime(2)=invtime(1)+int8(avi)*int8(1000)
          rh=0.; tc=0.; pp=0.
          nrh=0; ntc=0; npp=0
          lwrh=.true.;lwtc=.true.;lwpp=.true.
        endif
c
c
c
        if (iostat.eq.0.and.
     &      time.gt.invtime(1).and.time.le.invtime(2)) then
c         break up line and use data
          line=trim(line)//','
          j=1
          do while (len_trim(line).gt.index(line,','))
c           identify data field #j in line
            j=j+1
            line=line((index(line,',')+1):len_trim(line))
            i2=index(line,',')
            if (i2.eq.0) then
              i2=len_trim(line)
            else
              i2=i2-1
            endif
            if (index(line(1:i2),'*').eq.0
     &         .and.index(line(1:i2),'INF').eq.0
     &         .and.index(line(1:i2),'NAN').eq.0) then
c             convert only numeric values
              iotmp=0
              read (line(1:i2),*,iostat=iotmp) value
              if (iotmp.ne.0) then
                print *,datstr,': omitted unknown non-numric value'
     &                        ,line(1:i2)
              else
                if (j.eq.col_s(srh)) then
                  if (value.ge.limrrfl.and.value.le.limrrfh) then
                    rh=rh+value
                    nrh=nrh+1
                  else
                    if (lwrh) then
                      print *,datstr,' ref out of range: relhum ',value
                      lwrh=.false.
                    endif
                  endif
                endif
                if (j.eq.col_s(stc)) then
                  if (value.ge.limrtcl.and.value.le.limrtch) then
                    tc=tc+value
                    ntc=ntc+1
                  else
                    if (lwtc) then
                      print *,datstr,' ref out of range: temp. ',value
                      lwtc=.false.
                    endif
                  endif
                endif
                if (j.eq.col_s(spp)) then
                  if (value.ge.limrppl.and.value.le.limrpph) then
                    pp=pp+value
                    npp=npp+1
                  else
                    if (lwpp) then
                      print *,datstr,' ref out of range: press ',value
                      lwpp=.false.
                    endif
                  endif
                endif
              endif
            endif
          enddo
        endif
        call flush(6)
      enddo
c     close last file
      inquire(insfid,opened=openfile)
      if (openfile) close(insfid)

c
c     process fast data
c
      print *,'processing fast data'
c     initialize
      qm=0.
      flag=0
      nof=0 ! output files opened
      ofnew=.false. ! output file is new
      ifil=1 ! file pointer
      intv=1 ! interval pointer
      invtime(1)=timi+int8((intv-1)*avi)*int8(1000)
      invtime(2)=invtime(1)+int8(avi)*int8(1000)
      invarr(:,1)=time2arr(invtime(1))
      invarr(:,2)=time2arr(invtime(2))
      ofidx=0 ! current open file
      nbuf=0 ! buffer counter
      ofname=''
      open(intfid,file=trim(ppath)//'/'//trim(intname),status='replace')
      write (intfid,'(999(x,a))') 'doy1 h1 m1 doy2 h2 m2',
     &                 'q p_pa ncfile imedfile'
      open(flgfid,file=trim(opath)//'/'//trim(flgname),status='replace')
      write (flgfid,'(999(x,a))') 'doy1 h1 m1 doy2 h2 m2',
     &                 ((val(iv)//'_'//tst(it),iv=1,nval),it=1,ntst),
     &                 ((val(iv)//'_'//qmn(it),iv=1,nval),it=1,nqm)
c     loop intervals
      do while (ifil.le.nif.and.intv.le.ninv)
        if (ifil.ne.ofidx) then
          inquire(inffid,opened=openfile)
          if (openfile) close(inffid)
          open(inffid,file=ifname(ifidx(ifil)),status='old')
          print *,'opened ',ifil,trim(file(ifname(ifidx(ifil))))
          ofidx=ifil
          ilin=0 ! line number
        endif
        read(inffid,'(a)',iostat=iostat) line
        ilin=ilin+1 ! line number
c       read time
        i1=index(line,'"')+1
        i2=index(line(i1:),'"')
        if (ilin.le.4.or.i2-i1.lt.4) then
          time=-999999999
        else
          datstr=line(i1:i2)
          time=str2time(datstr)
        endif
        if (iostat.ne.0) then
c         next file
          ifil=ifil+1 ! file pointer
        endif
        if ((iostat.eq.0.and.time.gt.invtime(2)).or.ifil.gt.nif) then
c         next interval reached or end of last file
          if (nbuf.gt.0) then
           print *,'=====> ',timestr(invtime(2)),nbuf,' datapoints'
c replace slow values by fast values if missing
           if (isnan(s_pp(intv)).or.col_s(spp).lt.0) then
             pp=0.
             npp=0
             do n=1,nbuf
               if (notnan(ec(pres,n))) then
                 pp=pp+ec(pres,n)
                 npp=npp+1
               endif
             enddo
             if (npp.gt.0) then
               pp=pp/real(npp)
               s_pp(intv)=1000.*pp  ! kPa -> Pa
             endif
             if(verb>4)write(*,*)'replaced slow pressure',s_pp(intv)
             e=est*rh/100.
             s_qf(intv)=0.622*e/s_pp(intv)
             if(verb>4)write(*,*)'recalculated slow spec. humidity'
     &                          ,s_qf(intv)
           endif
c
c          do quality control --------------------------------
c
           call processing(mxrec)
c
c          ---------------------------------------------------
c
           write (*,'(9a10)') (varnamf(ii),ii=1,7)
           write (*,'(9g10.3)') (maxval(ec(ii,1:nbuf)),ii=1,7)
           write (*,'(9g10.3)') (minval(ec(ii,1:nbuf)),ii=1,7)
c          replace nan by special value, if wanted
           if (.not.isnan(outnan)) then
             do icol=1,6
               do j=1,nbuf
                 if (isnan(ec(icol,j))) ec(icol,j)=outnan
               enddo
             enddo
             print *,'nan replaced by ',outnan
           endif
c          look at the clock
           print *,'done processing'
c write despiked data
c determine if a new day requires a new output file
           write (oftmp,'(a,''_'',i4,''_'',i2.2,''_''i2.2,'//
     &             '''_0000'')') trim(ofini),(invarr(j,1),j=1,3)
           iof=0
           if (nof.gt.0) then
             do j=1,nof
               if (index(ofname(j),trim(oftmp)).gt.0) iof=j
             enddo
           endif
           if (iof.eq.0) then
             nof=nof+1
             if (nof.gt.sizeof(ofname)) then
               allocate(ofcopy(nof))
               ofcopy(1:sizeof(ofname))=ofname
               deallocate(ofname)
               allocate(ofname(nof))
               ofname=ofcopy
               deallocate(ofcopy)
             endif
             ofname(nof)=trim(dpath)//'/'//trim(oftmp)
             iof=nof
             ofnew=.true.
           endif
c NetCDF output for despiked data
           if (ncout) then
c create new output file
            if (ofnew) then
              nodat=1
c             ! create netCDF dataset: enter define mode
              status=nf90_create(trim(ofname(iof))//'.nc'
     &                          ,NF90_CLOBBER,ncid)
              if (status.ne.NF90_NOERR) call handle_err(status)
c             ! define dimensions: from name and length
              status=nf90_def_dim(ncid,'clock', NF90_UNLIMITED, dimid)
              if (status.ne.NF90_NOERR) call handle_err(status)
c             ! define variables: from name, type, dims
c             ! assign attribute values
              do icol=1,4
                status=nf90_def_var(ncid,timevar(icol),NF90_FLOAT
     &                             ,dimid,varid(icol))
                if (status.ne.NF90_NOERR) call handle_err(status)
                status=nf90_put_att(ncid, varid(icol)
     &                             ,'units',timeunit(icol))
                if (status.ne.NF90_NOERR) call handle_err(status)
              enddo
              do icol=1,6
                status=nf90_def_var(ncid,varnamf(icol),NF90_FLOAT
     &                             ,dimid,varid(icol+4))
                if (status.ne.NF90_NOERR) call handle_err(status)
                status=nf90_put_att(ncid, varid(icol+4)
     &                             ,'units',varunit(icol))
                if (status.ne.NF90_NOERR) call handle_err(status)
              enddo
              if (col_f(diag_csat).gt.0) then
                status=nf90_def_var(ncid,varnamf(diag_csat),NF90_FLOAT
     &                             ,dimid,varid(11))
                if (status.ne.NF90_NOERR) call handle_err(status)
              endif
              if (col_f(diag_irga).gt.0) then
                status=nf90_def_var(ncid,varnamf(diag_irga),NF90_FLOAT
     &                             ,dimid,varid(12))
                if (status.ne.NF90_NOERR) call handle_err(status)
              endif
              status=nf90_def_var(ncid,'clock',NF90_DOUBLE
     &                             ,dimid,clid)
              if (status.ne.NF90_NOERR) call handle_err(status)
c             ! end definitions: leave define mode
              status=nf90_enddef(ncid)
              if (status.ne.NF90_NOERR) call handle_err(status)
              ofnew=.false.
            else
c use existing output file
c             ! open existing netCDF dataset
              status=nf90_open(trim(ofname(iof))//'.nc'
     &                        ,NF90_WRITE, ncid)
              if (status.ne.NF90_NOERR) call handle_err(status)
            endif
c           ! provide new variable values
            do j=1,nbuf
              tmparr=time2arr(ectime(j))
              clock(j)=dble(tmparr(4))+dble(real(tmparr(5))/real(60))
     &                +dble(real(tmparr(6))/real(3600))
     &                +dble(real(tmparr(7))/real(3600000))
              nctime(1,j)=real(tmparr(1))
              nctime(2,j)=real(doy(tmparr(1),tmparr(2),tmparr(3)))
              nctime(3,j)=real(tmparr(4)*100+tmparr(5))
              nctime(4,j)=real(tmparr(6))+real(tmparr(7))/real(1000)
            enddo
            status=nf90_put_var(ncid, clid
     &           ,clock(1:nbuf)
     &           ,start=spread(nodat,1,1)
     &           ,count=spread(nbuf,1,1))
            do icol=1,4
              status=nf90_put_var(ncid, varid(icol)
     &           ,nctime(icol,1:nbuf)
     &           ,start=spread(nodat,1,1)
     &           ,count=spread(nbuf,1,1))
              if (status.ne.NF90_NOERR) call handle_err(status)
            enddo
            do icol=1,6
              status=nf90_put_var(ncid, varid(icol+4)
     &           ,ec(icol,1:nbuf)
     &           ,start=spread(nodat,1,1)
     &           ,count=spread(nbuf,1,1))
              if (status.ne.NF90_NOERR) call handle_err(status)
            enddo
            if (col_f(diag_csat).gt.0) then
              status=nf90_put_var(ncid, varid(11)
     &           ,float(csat(1:nbuf))
     &           ,start=spread(nodat,1,1)
     &           ,count=spread(nbuf,1,1))
                if (status.ne.NF90_NOERR) call handle_err(status)
            endif
            if (col_f(diag_irga).gt.0) then
              status=nf90_put_var(ncid, varid(12)
     &           ,float(irga(1:nbuf))
     &           ,start=spread(nodat,1,1)
     &           ,count=spread(nbuf,1,1))
              if (status.ne.NF90_NOERR) call handle_err(status)
            endif
c           ! close: save new netCDF dataset
            status=nf90_close(ncid)
            if (status.ne.NF90_NOERR) call handle_err(status)
            nodat=nodat+nbuf
           endif
           if (toaout) then
c TOA5 output for despiked data
            if (ofnew) then
c create new output file
              open(toafid,file=trim(ofname(iof))//'.toa5'
     &            ,status='replace')
              write (toafid,'(a)') '"TOA5",,,,,,,'
              write (toafid,'(a)')
     &                         '"TIMESTAMP","RECORD","Ux","Uy","Uz"'//
     &                         ',"co2","h2o","Ts","press"'//
     &                         ',"diag_csat","diag_irga"'
              write (toafid,'(a)') '"TS","RN","m/s","m/s","m/s"'//
     &                         ',"mg/m^3","g/m^3","C","kPa"'//
     &                         ',"unitless","unitless"'
              write (toafid,'(a)') ' "","","Smp","Smp","Smp"'//
     &                         ',"Smp","Smp","Smp","Smp"'//
     &                         ',"Smp","Smp"'
              ofnew=.false.
c use existing output file
            else
              open(toafid,file=trim(ofname(iof))//'.toa5',status='old'
     &               ,position='append')
            endif
            do j=1,nbuf
              outstr=','
              ptr=len_trim(outstr)+1
              write (outstr(ptr:len(outstr)),*) irec(j)
              do icol=1,7
                ptr=len_trim(outstr)+1
                if (isnan(ec(icol,j))) then
                  write(outstr(ptr:len(outstr)),'(a)') ',"NAN"'
                else
                  write(outstr(ptr:len(outstr)),'(a1,f16.6)')
     &              ',',ec(icol,j)
                endif
              enddo
              ptr=len_trim(outstr)+1
              write (outstr(ptr:len(outstr)),*) ',',csat(j)
              ptr=len_trim(outstr)+1
              write (outstr(ptr:len(outstr)),*) ',',irga(j)
              ptr=1
              do while (ptr.lt.len_trim(outstr))
                if (outstr(ptr:ptr).eq.' ') then
                  outstr(ptr:(len_trim(outstr)))
     &            =outstr((ptr+1):len_trim(outstr))//' '
                else
                  ptr=ptr+1
                endif
              enddo
              write (toafid,'(''"'',a22,''"'',a)')
     &              timestr(ectime(j)),trim(outstr)
            enddo
            close (toafid)
           endif
c write slow data to interval file
           write (intfid,
     &       '(2(i3.3,x,i2.2,x,i2.2,x)'//
     &       ',f10.8,x,f8.1,x,a,x,a)')
     &       doy(invarr(1,1),invarr(2,1),invarr(3,1)),
     &       invarr(4,1),invarr(5,1),
     &       doy(invarr(1,2),invarr(2,2),invarr(3,2)),
     &       invarr(4,2),invarr(5,2),
     &       s_qf(intv),s_pp(intv),
     &       trim(oftmp)//'.nc',trim(oftmp)//'.imed'
c convert all +Inf,-Inf into nan
           do it=1,nqm
             do iv=1,nval
               if (qm(iv,it).eq.plus_inf
     &            .or.qm(iv,it).eq.minus_inf) then
                 qm(iv,it)=nan
               endif
             enddo
           enddo
c replace nan by special value, if wanted
           if (.not.isnan(outnan)) then
             do icol=1,6
               do j=1,nbuf
                 if (isnan(ec(icol,j))) ec(icol,j)=outnan
               enddo
             enddo
           endif
c write flags to flags file
           write (fmt,'(a,i3.3,a,i3.3,a)')
     &       '(2(i3.3,x,i2.2,x,i2.2,x),'
     &       ,nval*ntst,'(x,i1),'
     &       ,nval*nqm,'(x,g11.4))'
           write (flgfid,trim(fmt))
     &       doy(invarr(1,1),invarr(2,1),invarr(3,1)),
     &       invarr(4,1),invarr(5,1),
     &       doy(invarr(1,2),invarr(2,2),invarr(3,2)),
     &       invarr(4,2),invarr(5,2),
     &       ((flag(iv,it),iv=1,nval),it=1,ntst),
     &       ((qm(iv,it),iv=1,nval),it=1,nqm)
c           look at the clock
           print *,'data written'
           qm=0.
           flag=0
          else
           print *,timestr(invtime(2)),' no data'
          endif
           print *,datstr,' done. current time:',Ctime(int(time8()))
          call flush(6)
c         reset fields
          intv=intv+1 ! interval pointer
          invtime(1)=timi+int8((intv-1)*avi)*int8(1000)
          invtime(2)=invtime(1)+int8(avi)*int8(1000)
          invarr(:,1)=time2arr(invtime(1))
          invarr(:,2)=time2arr(invtime(2))
          nbuf=0  ! data counter
          ec=nan
          csat=0
          irga=0
        endif
c
c process new data line
c
        if (iostat.eq.0.and.
     &      time.gt.invtime(1).and.time.le.invtime(2)) then
c         check allocated memory
          if (nbuf+1.ge.sizeof(ectime)) then
            write(*,*) 'ERROR: more data than expected ! ',datstr
            stop
          endif
c         break up line and use data
          line=trim(line)//','
          j=1
          do while (len_trim(line).gt.index(line,','))
            j=j+1
            line=line((index(line,',')+1):len_trim(line))
            i2=index(line,',')
            if (i2.eq.0) then
              i2=len_trim(line)
            else
              i2=i2-1
            endif
c recognize values and NAN
            if (i2.lt.1
     &         .or.index(line(1:i2),'*').ne.0
     &         .or.index(line(1:i2),'INF').ne.0
     &         .or.index(line(1:i2),'NAN').ne.0) then
              value=nan
            else
              iotmp=0
              read (line(1:i2),*,iostat=iotmp) value
              if (iotmp.ne.0) then
                print *,'unknown non-number (set to nan): ',line(1:i2)
                value=nan
              endif
            endif
c put values into arrays
            if (j.eq.2) irec(nbuf+1)=nint(value)
            do ic=1,7
              if (j.eq.col_f(ic)) ec(ic,nbuf+1)=value
            enddo
            if (j.eq.col_f(diag_csat)) csat(nbuf+1)=nint(value)
            if (j.eq.col_f(diag_irga)) irga(nbuf+1)=nint(value)
          enddo
          ectime(nbuf+1)=time
          nbuf=nbuf+1
        endif
      enddo
      close(inffid)
      close(flgfid)
      close(intfid)
      close(flgfid)
      print *,'finished finally at ',Ctime(int(time8()))
c----------------------------------------------------------------------
      contains
c----------------------------------------------------------------------
      subroutine processing (mxrec)
      implicit none
      integer, intent(in) :: mxrec
      integer v,jj,inan,irm,irat
      real :: qec(mxrec),hdi(mxrec),ratio,meanratio,linrat
      real :: ppm(mxrec)
      real :: rho,t_pp
      logical :: isna(mxrec)
      logical :: ch(nval,mxrec)
!       print *,'processing'
      ch=.false.
c conversions
      do n=1,nbuf
c air pressure
        if (notnan(ec(pres,n))) then
          t_pp=1000.*ec(pres,n)             ! kPa -> Pa
          if(verb>4)write(*,*)'using pressure: fast',t_pp
        else if (notnan(s_pp(intv))) then
          t_pp=s_pp(intv)                   ! in Pa
          if(verb>4)write(*,*)'using pressure: slow',t_pp
        else
          t_pp=nan
          if(verb>4)write(*,*)'using pressure: nan',t_pp
        endif
c dry air density
        if (notnan(s_pp(intv)).and.notnan(s_tc(intv))) then
          rho=s_pp(intv)/(287*(273.15+s_tc(intv))) ! p in Pa
          if(verb>4)write(*,*)'using temperature: slow',rho
        else if (notnan(s_pp(intv)).and.notnan(ec(ts,n))) then
          rho=s_pp(intv)/(287*(273.15+ec(ts,n)))  ! p in Pa
          if(verb>4)write(*,*)'using temperature: fast',rho
        else
          rho=nan
          if(verb>4)write(*,*)'using density: nan',rho
        endif

c specific humidity
        if (notnan(ec(h2o,n)).and.notnan(rho)) then
          qec(n)=(ec(h2o,n)*0.001/rho)
          if(verb>4)write(*,*)'using h2o: fast',qec(n)
        else
          qec(n)=nan
          if(verb>4)write(*,*)'using h2o: nan',qec(n)
        endif
c specific co2 concentration
        if (notnan(ec(co2,n)).and.notnan(ec(ts,n))) then
          ppm(n)=(ec(co2,n)/44.)*8.314
     &          *(ec(ts,n)+273.15)/(t_pp/1000.)
c             c02/44 in g, pres in kPa (pa/1000)=> ppm in 10^-6 aka umol/mol
          if(verb>4)write(*,*)'using co2: fast',ppm(n)
        else
          ppm(n)=nan
          if(verb>4)write(*,*)'using co2: nan',ppm(n)
        endif
      enddo
c treat missing or scrambled diagnostics
      ii=0
      irat=0
      meanratio=0.
      do n=1,nbuf
c       move csat quality bits left
        if (flag_camp_none) then
c         pretend everything is normal
          csat(n)= 0 + mod(nbuf,64)
        else if (flag_camp_ex) then
          if (csat(n).le.4096) then
            csat(n)=csat(n)*4096+mod(nbuf,64)
          else
            write (0,*) 'ERROR: CSAT3 flags NOT scrambled by the'//
     &             'example program, remove directive to unscramble'
            stop
          endif
        endif
        if (flag_irga_none) then
c           pretend everything is normal
            irga(n)=249
        else if (flag_irga_est) then
c         flag unrealitsic humidities
          if (notnan(s_qf(intv)).and.notnan(qec(n))) then
            ratio=qec(n)/s_qf(intv)
            meanratio=meanratio+ratio
            irat=irat+1
          else
            ratio=nan
          endif
          if (isnan(ec(h2o,n)).or.isnan(ec(co2,n))
     &        .or.(notnan(ratio)
     &             .and.(ratio.lt.0.75.or.ratio.gt.1.5))) then
!            print *,rho,s_qf(k),q,pres(n),s_pp(k)
            irga(n)=0
            ii=ii+1
          else
            irga(n)=240
          endif
        endif
      enddo
      if (flag_irga_est) then
        if (irat.gt.0) then
          meanratio=meanratio/real(irat)
        else
          meanratio=0.
        endif
        if (ii.gt.0) then
          print *,'mean q ratio ',meanratio,'   ',ii,' irga flagged'
        endif
      endif
c
c remove flagged values and NANs
c
c       csatmask=b'1111000000000000' ! bits that must me lo
c       irgamask=b'11110000'         ! bits that must be hi
c       agclimit=60.
c CSAT3
      inan=0;irm=0
      isna=.false.
      ii=0
      do j=1,nbuf
c       if one component or ts is nan or csat is flagged
        if (isnan(ec(ux,j)).or.isnan(ec(uy,j)).or.isnan(ec(ux,j))
     &      .or.isnan(ec(ts,j)).or.iand(csat(j),csatmask).gt.0)then
c         count gap lengt
          ii=ii+1
          inan=inan+1
          isna(j)=.true.
          if (bad_remove) then
            ec(ux,j)=nan
            ch(ux,j)=.true.
            ec(uy,j)=nan
            ch(uy,j)=.true.
            ec(ux,j)=nan
            ch(ux,j)=.true.
            ec(ts,j)=nan
            ch(ts,j)=.true.
          endif
c       if gap ends
        else if (ii.gt.0) then
c         if gap is not too long: interpolate
          if (ii.le.spco.and.bad_interpol) then
c           interpolate gaps iside data
            if (ii.lt.j-1) then
              do jj=j-ii-1,j-1
                linrat=real(jj-(j-ii-1))/real(ii+1)
                ec(ux,jj)=ec(ux,j-ii-1)+(ec(ux,j)-ec(ux,j-ii-1))*linrat
                ch(ux,jj)=.true.
                ec(uy,jj)=ec(uy,j-ii-1)+(ec(uy,j)-ec(uy,j-ii-1))*linrat
                ch(uy,jj)=.true.
                ec(uz,jj)=ec(uz,j-ii-1)+(ec(uz,j)-ec(uz,j-ii-1))*linrat
                ch(ux,jj)=.true.
                ec(ts,jj)=ec(ts,j-ii-1)+(ec(ts,j)-ec(ts,j-ii-1))*linrat
                ch(ts,jj)=.true.
              enddo
c           interpolate gap at the beginning
            else
              do jj=1,j-1
                ec(ux,jj)=ec(ux,j)
                ch(ux,jj)=.true.
                ec(uy,jj)=ec(uy,j)
                ch(uy,jj)=.true.
                ec(uz,jj)=ec(uz,j)
                ch(uz,jj)=.true.
                ec(ts,jj)=ec(uz,j)
                ch(ts,jj)=.true.
              enddo
            endif
            irm=irm+ii
          else
          endif
          ii=0
        endif
      enddo
c     interpolate gap at the end
      if (ii.gt.0.and.ii.le.spco.and.ii.lt.nbuf.and.bad_interpol) then
              do jj=nbuf-ii+1,nbuf
                ec(ux,jj)=ec(ux,nbuf-ii)
                ch(ux,jj)=.true.
                ec(uy,jj)=ec(uy,nbuf-ii)
                ch(uy,jj)=.true.
                ec(uz,jj)=ec(uz,nbuf-ii)
                ch(uz,jj)=.true.
                ec(ts,jj)=ec(uz,nbuf-ii)
                ch(ts,jj)=.true.
              enddo
              irm=irm+ii
      endif
c     count nan values
      ii=0
      do j=1,nbuf
        if (isna(j)) ii=ii+1
      enddo
      qm(ux:uz,qmnan)=real(ii)/real(nbuf)
      qm(ts,qmnan)   =real(ii)/real(nbuf)
      if (inan.gt.0) print *,'NAN values CSAT :',inan,' removed:',irm
c     LICOR
      inan=0;irm=0
      isna=.false.
      ii=0
      do j=1,nbuf
c       if one gas is nan or agc is elevated or licor is flagged
        agc=real(iand(irga(j),15))*6.25
        if (isnan(ec(h2o,j)).or.isnan(ec(co2,j))
     &      .or.iand(irga(j),irgamask).ne.irgamask
     &      .or.agc.gt.agclimit)then
c         count gap lengt
          ii=ii+1
          inan=inan+1
          isna(j)=.true.
          if (bad_remove) then
            ec(h2o,j)=nan
            ch(h2o,j)=.true.
            ec(co2,j)=nan
            ch(co2,j)=.true.
          endif
!           print *,ii,j
c       if gap ends
        else if (ii.gt.0) then
c         if gap is not too long: interpolate
          if (ii.le.spco.and.bad_interpol) then
c           interpolate gaps iside data
            if (ii.lt.j-1) then
              do jj=j-ii-1,j-1
                linrat=real(jj-(j-ii-1))/real(ii+1)
                ec(h2o,jj)=ec(h2o,j-ii-1)
     &                    +(ec(h2o,j)-ec(ux,j-ii-1))*linrat
                ch(h2o,jj)=.true.
                ec(co2,jj)=ec(co2,j-ii-1)
     &                    +(ec(co2,j)-ec(uy,j-ii-1))*linrat
                ch(co2,jj)=.true.
              enddo
c           interpolate gap at the beginning
            else
              do jj=1,j-1
                ec(h2o,jj)=ec(h2o,j)
                ch(h2o,jj)=.true.
                ec(co2,jj)=ec(co2,j)
                ch(co2,jj)=.true.
              enddo
            endif
            irm=irm+ii
          else
          endif
          ii=0
        endif
      enddo
c     interpolate gap at the end
      if (ii.gt.0.and.ii.le.spco.and.bad_interpol) then
        if (ii.lt.nbuf) then
              do jj=nbuf-ii+1,nbuf
                ec(h2o,jj)=ec(h2o,nbuf-ii)
                ch(h2o,jj)=.true.
                ec(co2,jj)=ec(co2,nbuf-ii)
                ch(co2,jj)=.true.
              enddo
            irm=irm+ii
        else
          ec(h2o,1:nbuf)=nan
          ch(h2o,1:nbuf)=.true.
          ec(co2,1:nbuf)=nan
          ch(co2,1:nbuf)=.true.
        endif
      endif
c     count nan values
      ii=0
      do j=1,nbuf
        if (isna(j)) ii=ii+1
      enddo
      qm(h2o,qmnan)=real(ii)/real(nbuf)
      qm(co2,qmnan)=real(ii)/real(nbuf)
      if (inan.gt.0) print *,'NAN values LiCor:',inan,' removed:',irm
c
c     Quality checks:
c     letter mark tests after Vickers & Mahrt
c     numbers mark extended tests and corrections
c
c     time between data points
      dt=real(ectime(nbuf)-ectime(1))/(1000.*real(nbuf))
c     d. Absolute limits
      if (.not.disable(lim)) then
        call qclimit (ec(ux,:),ec(uy,:),ec(uz,:)
     &               ,ec(ts,:),qec,ppm,mxrec,nbuf
     &               ,limu,limw,limtl,limth,limql,limqh,limcl,limch
     &               ,flag(1:6,lim))
      else
        flag(:,lim)=0
      endif
c     a. Spikes
      if (.not.disable(spk)) then
!         wid=(L1)/((invtime(2)-invtime(1))/(1000.*real(nbuf)))
        wid=int(real(L1)/dt)
        do v=1,6
          tmpec=ec(v,:)
          call qcspike(tmpec,mxrec,nbuf,wid,spth,spin,spco,spcr,spfill
     &                ,qm(v,qmspk),flag(v,spk))
          if (despike.eq.spk) then
            do i=1,nbuf
              if (ec(v,i).ne.tmpec(i)) ch(v,i)=.true.
            enddo
            ec(v,:)=tmpec
          endif
!           if (flag(v,spk).eq.2) print *,'  ',val(v)
        enddo
      else
        flag(:,spk)=0
        qm(:,qmspk)=nan
      endif
c     9. Spikes based on change rate
      if (.not.disable(spk)) then
        mrate(1)=chr_u
        mrate(2)=chr_u
        mrate(3)=chr_w
        mrate(4)=chr_t
        mrate(5)=chrh2o
        mrate(6)=chrco2
        do v=1,6
          tmpec=ec(v,:)
          call qcratespike (tmpec,mxrec,nbuf,mrate(v),chrcr,spfill
     &                     ,qm(v,qmrat),qm(v,qmcsp),flag(v,chr))
          if (despike.eq.chr) then
            do i=1,nbuf
              if (ec(v,i).ne.tmpec(i)) ch(v,i)=.true.
            enddo
            ec(v,:)=tmpec
          endif
        enddo
      endif
c     10. Spikes based on median absolute deviation
      if (.not.disable(mad)) then
        do v=1,6
          tmpec=ec(v,:)
          call qcmadspike (tmpec,mxrec,nbuf,mader,madth,madcr,spfill
     &                    ,qm(v,qmmsp),flag(v,mad))
          if (despike.eq.mad) then
            do i=1,nbuf
              if (ec(v,i).ne.tmpec(i)) ch(v,i)=.true.
            enddo
          ec(v,:)=tmpec
          endif
        enddo
      else
        flag(:,mad)=0
!         qm(:,qmspk)=nan
      endif
c     b. Amplitude Resolution
      if (.not.disable(res)) then
        wid=widampres
        do v=1,6
          call qcampres(ec(v,:),mxrec,nbuf,wid,mxem
     &                ,qm(v,qmebi),flag(v,res))
!           if (flag(v,res).eq.2) print *,'  ',val(v)
        enddo
      else
        flag(:,res)=0
        qm(:,qmebi)=nan
      endif
c     c. Dropouts
      if (.not.disable(drp)) then
        wid=widdropout
        do v=1,6
          call qcdropout(ec(v,:),mxrec,nbuf,wid,maxcon1,maxcon2
     &                  ,qm(v,qmcon),flag(v,drp))
!           if (flag(v,drp).eq.2) print *,'  ',val(v)
        enddo
      else
        flag(:,drp)=0
        qm(:,qmcon)=nan
      endif
c     e. Higher Moments
      if (.not.disable(mom)) then
        do v=1,6
          call qchimom(ec(v,:),mxrec,nbuf,maxskew,minkurt,maxkurt
     &                ,qm(v,qmskw),qm(v,qmkrt),flag(v,mom))
!           if (flag(v,mom).eq.2) print *,'  ',val(v)
        enddo
      else
        flag(:,mom)=0
        qm(:,qmskw)=nan
        qm(:,qmkrt)=nan
      endif
c     13. Higher moments compared to beta distribution
      if (.not.disable(bet)) then
        do v=1,6
          call qcbeta(ec(v,:),mxrec,nbuf,bettol,(betdet.ne.0)
     &               ,qm(v,qmbdv),partmp,flag(v,bet))
          qm(v,qmbpp)=partmp(1)
          qm(v,qmbpq)=partmp(2)
          qm(v,qmbpi)=partmp(3)
          qm(v,qmbpx)=partmp(4)
        enddo
      else
        flag(:,bet)=0
        qm(:,qmbdv)=nan
        qm(:,qmbpp)=nan
        qm(:,qmbpq)=nan
        qm(:,qmbpi)=nan
        qm(:,qmbpx)=nan
      endif
c     h. Lag correlation
      if (.not.disable(lag)) then
!         wid=(L2)/((invtime(2)-invtime(1))/(1000.*real(nbuf)))
        wid=int(real(L2)/dt)
        call qclagcor (ec(h2o,:),ec(uz,:),mxrec,nbuf,wid
     &                ,qm(1,qmlag),flag(1,lag))
        flag(2:nval,lag)=flag(1,lag)
        qm(2:6,qmlag)=qm(1,qmlag)
      else
        flag(:,lag)=0
        qm(:,qmlag)=nan
      endif
c     i. covariance maximization by lag correction
      if (.not.disable(cmx)) then
        qm(:,qmcmx)=nan
        wid=int(real(L2)/(real(invtime(2)-invtime(1))
     &                       /(1000.*real(nbuf))))
        call dolagcor(ec(ux,:),ec(uy,:),ec(uz,:),posson,poshyg
     &         ,uyaw,xyaw,mxrec,nbuf,wid,dt,ec(h2o,:),qm(h2o,qmcmx))
        call dolagcor(ec(ux,:),ec(uy,:),ec(uz,:),posson,posco2
     &         ,uyaw,xyaw,mxrec,nbuf,wid,dt,ec(co2,:),qm(co2,qmcmx))
      endif
c     16. Fraction of surviving data
      if (.not.disable(srv)) then
        do v=1,6
          surv=real(nbuf-count(ch(v,1:nbuf)))/real(nbuf)
          flag(v,srv)=0
          if (surv.lt.msurv1) flag(v,srv)=1
          if (surv.lt.msurv2) flag(v,srv)=2
          qm(v,qmsrv)=surv
        enddo
      else
        flag(:,vst)=0
        qm(:,qmvst)=nan
      endif
c     f. Discontinuities
      if (.not.disable(dis)) then
!         wid=(L1)/((invtime(2)-invtime(1))/(1000.*real(nbuf)))
        wid=int(real(L1)/dt)
        do v=1,6
          call qcdisco(ec(v,:),mxrec,nbuf,wid
     &                ,qm(v,qmtrs),qm(v,qmvrn),flag(v,dis))
!           if (flag(v,dis).eq.2) print *,'  ',val(v)
        enddo
      else
        flag(:,dis)=0
        qm(:,qmtrs)=nan
        qm(:,qmvrn)=nan
      endif
c     g. Nonsationarity
      if (.not.disable(nst)) then
        hdi=90.
        call qcnonstat (ec(ux,:),ec(uy,:),hdi,mxrec,nbuf,minred,maxrn
     &               ,qm(1,qmred),qm(1,qmrnu),qm(1,qmrnv),qm(1,qmrns)
     &               ,flag(1,nst))
        flag(2:6,nst)=flag(1,nst)
        do v=qmred,qmrns
          qm(2:6,v)=qm(1,v)
        enddo
      else
        flag(:,nst)=0
        do v=qmred,qmrns
          qm(:,v)=nan
        enddo
      endif
c     11. Stationarity following Foken & Wichura
      if (.not.disable(fws)) then
        do v=1,6
         if (v.ne.3)
     &    call qcfwstat (ec(uz,:),ec(v,:),mxrec,nbuf,fwsub
     &                  ,fwlim1,fwlim2
     &                  ,qm(v,qmfwd),flag(v,fws))
        enddo
      else
        flag(:,fws)=0
        qm(:,qmfwd)=nan
      endif
c     12. Stationarity from flux by linear trend
      if (.not.disable(cot)) then
        do v=4,6
          call qccotrend (ec(uz,:),ec(v,:),mxrec,nbuf,cotlimit
     &                   ,qm(v,qmtrd),flag(v,cot))
        enddo
      else
        flag(:,cot)=0
        qm(:,qmtrd)=nan
      endif
c     14. Stationarity of variance
      if (.not.disable(vst)) then
!         wid=(L1)/((invtime(2)-invtime(1))/(1000.*real(nbuf)))
        wid=int(real(L1)/dt)
        do v=1,6
          call qcvarstat (ec(v,:),mxrec,nbuf,wid,vstlim
     &                ,qm(v,qmvst),flag(v,vst))
        enddo
      else
        flag(:,vst)=0
        qm(:,qmvst)=nan
      endif
c     15. turbulent fraction
      if (.not.disable(ftu)) then
!         wid=real(Lf)/((invtime(2)-invtime(1))/(1000.*real(nbuf)))
        wid=int(real(Lf)/dt)
        do v=1,6
          if (v.ne.3)
     &      call qcfturb (ec(uz,:),ec(v,:),mxrec,nbuf,wid
     &                  ,ftmin1,ftmin2
     &                  ,qm(v,qmftu),flag(v,ftu))
        enddo
      else
        flag(:,ftu)=0
        qm(:,qmftu)=nan
      endif

      end subroutine
c----------------------------------------------------------------------
      subroutine handle_err(status)
      implicit none
        integer, intent ( in) :: status
        if(status /= nf90_noerr) then
          print *, trim(nf90_strerror(status))
          stop 'Stopped'
        end if
      end subroutine handle_err
c----------------------------------------------------------------------
      subroutine preconfig(qccfile,path,prefix)
c
c get config values for quality checks
c
      implicit none
      character(len=*) :: qccfile,path,prefix
      character (len=1024) :: iline,filename
      character (len=32) :: token
      integer:: iotmp,iconf
      logical:: file
c
c
c first set defaults
c
c slow reference consitency limits
      limrrfl=0.
      limrrfh=100.
      limrtcl=-30.
      limrtch=50.
      limrppl=750.
      limrpph=1100.
c instrument flags
      csatmask=b'1111000000000000' ! bits that must me lo
      irgamask=b'11110000'         ! bits that must be hi
      agclimit=70.
c 1 spikes
      L1=300
      spth=3.5
      spin=0.2
      spco=3
      spcr=0.01
c 2 amplitude resolution
      widampres=1000
      mxem=0.5
c 3 dropouts
      widdropout=1000
      maxcon1=0.10
      maxcon2=0.06
c 4 absolute limits
      limu=50.
      limw=10.
      limtl=-20.
      limth=50.
      limql=0.
      limqh=30.
      limcl=30.
      limch=1000.
c 5 higher moments
      maxskew(1)=1
      maxskew(2)=2
      minkurt(1)=2
      maxkurt(1)=5
      minkurt(2)=1
      maxkurt(2)=8
c 7 nonstationarity
      minred=0.9
      maxrn=0.5
c 8 lag correlation
      L2=2
c 9 change rate spikes
      chr_u=5.        !m/s
      chr_w=5.        !m/s
      chr_t=5.        !K
      chrh2o=3.6      !g/m^3  (0.714 kg/m^3 *  5.E-3 mol/mol)
      chrco2=20.      !mg/m^3 (1.960 kg/m^3 * 10.E-6 mol/lol)
      chrcr=0.01
c 10 mad spikes
      mader=0
      madth=1.48*7.0
      madcr=0.01
c 11 stationariry after Foken & Wichura
      fwsub=6
      fwlim1=0.30
      fwlim2=0.75
c 12 stationarity from flux by linear trend
      cotlimit=0.30
c 13 Higher moments compared to beta distribution
      bettol=1.
      betdet=1.
c 14 Stationarity of variance
      vstlim=3.
c 15 Turbulent fraction
      Lf=75
      ftmin1=0.70
      ftmin2=0.50
c 16 Surving values
      msurv1=0.99
      msurv2=0.90
c value representing nans in despiked output
      spfill=1     ! interpolate spikes
      outnan=-9999.
c
c then read configuartion file if present
c
c decide to read separate file of command buffer
      if (trim(qccfile).ne.'-') then
        file=.true.
      else
        file=.false.
      endif
!       print *,'#',qccfile,'#',path,'#',prefix,'#',file
c open file if needed
      if (file) then
        filename=trim(path)//'/'//trim(qccfile)
        open (qccfid,file=trim(filename),status='old',iostat=iostat)
        if (iostat.eq.0) then
          print *,'reading qc configuration from ',trim(qccfile)
        else
          print *,'ERROR: failed to open qc configuration file: '
     &           ,trim(qccfile)
          stop
        endif
      else
        print *,'reading qc configuration from command buffer'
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
c         ignore comment lines and EOF
          if (iostat.eq.0.and.index(iline,'#').ne.1) then
c           strip appended comments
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
!             print *,trim(iline)
              token=iline(1:(index(iline,' ')-1))
              iotmp=0
              read(iline((index(iline,' ')+1):len_trim(iline)),*
     &            ,iostat=iotmp) value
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
          read(confval(iconf),*,iostat=iotmp) value
          if (index(token,trim(upcase(prefix))).ne.1) then
            token=''
            iotmp=1
          else
            token=token(len_trim(prefix)+1:)
          endif
        endif
        if (iotmp.ne.0) value=nan
c interpret declarations:
c ignore others
        if (token.eq.'') then
c slow reference consitency limits
        else if (trim(token).eq.upcase('limrrfl')) then
          limrrfl=value
        else if (trim(token).eq.upcase('limrrfh')) then
          limrrfh=value
        else if (trim(token).eq.upcase('limrtcl')) then
          limrtcl=value
        else if (trim(token).eq.upcase('limrtch')) then
          limrtch=value
        else if (trim(token).eq.upcase('limrppl')) then
          limrppl=value
        else if (trim(token).eq.upcase('limrpph')) then
          limrpph=value
c instrument flags
        else if (trim(token).eq.upcase('csatmask')) then
          csatmask=nint(value)
        else if (trim(token).eq.upcase('irgamask')) then
          irgamask=nint(value)
        else if (trim(token).eq.upcase('agclimit')) then
          agclimit=value
c 1 spikes
        else if (trim(token).eq.upcase('L1')) then
          L1=int(value)
        else if (trim(token).eq.upcase('spth')) then
          spth=value
        else if (trim(token).eq.upcase('spin')) then
          spin=value
        else if (trim(token).eq.upcase('spco')) then
          spco=nint(value)
        else if (trim(token).eq.upcase('spcr')) then
          spcr=value
c 2 amplitude resolution
        else if (trim(token).eq.upcase('widampres')) then
          widampres=nint(value)
        else if (trim(token).eq.upcase('mxem')) then
          mxem=value
c 3 dropouts
        else if (trim(token).eq.upcase('widdropout')) then
          widdropout=nint(value)
        else if (trim(token).eq.upcase('maxcon1')) then
          maxcon1=value
        else if (trim(token).eq.upcase('maxcon2')) then
          maxcon2=value
c 4 absolute limits
        else if (trim(token).eq.upcase('limu')) then
          limu=value
        else if (trim(token).eq.upcase('limw')) then
          limw=value
        else if (trim(token).eq.upcase('limtl')) then
          limtl=value
        else if (trim(token).eq.upcase('limth')) then
          limth=value
        else if (trim(token).eq.upcase('limql')) then
          limql=value
        else if (trim(token).eq.upcase('limqh')) then
          limqh=value
        else if (trim(token).eq.upcase('limcl')) then
          limcl=value
        else if (trim(token).eq.upcase('limch')) then
          limch=value
c 5 higher moments
        else if (trim(token).eq.upcase('maxskew_1')) then
          maxskew(1)=value
        else if (trim(token).eq.upcase('maxskew_2')) then
          maxskew(2)=value
        else if (trim(token).eq.upcase('minkurt_1')) then
          minkurt(1)=value
        else if (trim(token).eq.upcase('maxkurt_1')) then
          maxkurt(1)=value
        else if (trim(token).eq.upcase('minkurt_2')) then
          minkurt(2)=value
        else if (trim(token).eq.upcase('maxkurt_2')) then
          maxkurt(2)=value
c 7 nonstationarity
        else if (trim(token).eq.upcase('minred')) then
          minred=value
        else if (trim(token).eq.upcase('maxrn')) then
          maxrn=value
c 8 lag correlation
        else if (trim(token).eq.upcase('L2')) then
          L2=int(value)
c 9 change rate spikes
        else if (trim(token).eq.upcase('chr_u')) then
          chr_u=value
        else if (trim(token).eq.upcase('chr_w')) then
          chr_w=value
        else if (trim(token).eq.upcase('chr_t')) then
          chr_t=value
        else if (trim(token).eq.upcase('chrh2o')) then
          chrh2o=value
        else if (trim(token).eq.upcase('chrco2')) then
          chrco2=value
        else if (trim(token).eq.upcase('chrcr')) then
          chrcr=value
c 10 mad spikes
        else if (trim(token).eq.upcase('mader')) then
          mader=nint(value)
        else if (trim(token).eq.upcase('madth')) then
          madth=value
        else if (trim(token).eq.upcase('madcr')) then
          madcr=value
c 11 stationariry after Foken & Wichura
        else if (trim(token).eq.upcase('fwlim1')) then
          fwlim1=value
        else if (trim(token).eq.upcase('fwlim2')) then
          fwlim2=value
        else if (trim(token).eq.upcase('fwsub')) then
          fwsub=int(value)
c 12 stationarity from flux by linear trend
        else if (trim(token).eq.upcase('cotlimit')) then
          cotlimit=value
c 13 Higher moments compared to beta distribution
        else if (trim(token).eq.upcase('bettol')) then
          bettol=value
        else if (trim(token).eq.upcase('betdet')) then
          betdet=value
c 14 Stationarity of variance
        else if (trim(token).eq.upcase('vstlim')) then
          vstlim=value
c 16 Surving values
        else if (trim(token).eq.upcase('Lf')) then
          Lf=int(value)
        else if (trim(token).eq.upcase('ftmin1')) then
          ftmin1=value
        else if (trim(token).eq.upcase('ftmin2')) then
          ftmin2=value
c 16 Surving values
        else if (trim(token).eq.upcase('msurv1')) then
          msurv1=value
        else if (trim(token).eq.upcase('msurv2')) then
          msurv2=value
c value representing nans in despiked output
        else if (trim(token).eq.upcase('spfill')) then
          spfill=int(value)
        else if (trim(token).eq.upcase('outnan')) then
          outnan=value
        else
          print *,'WARNING: unkown config value: ',token
        endif
        iconf=iconf+1
        if (.not.file.and.iconf.gt.nconf) then
          iostat=-2
        endif
      enddo
      if (file) then
        close(qccfid)
      endif
      print *,'done reading qc configuration values:',iconf-1
      end subroutine
c----------------------------------------------------------------------
      subroutine fast_columns (fccfile,path,prefix)
c
c     parse csi2ncdf fomat description
c
      implicit none
      character (len=*) :: fccfile,path,prefix
      character (len=1024) :: iline,filename
      character (len=32) :: vn,vu
      integer :: vc,ic,iv,il,ii,iu
c reset columns and open file
      col_f=-1
c select source: buffer or file
      if (fccfile.eq.'-') then
       print *,'reading fast data format from command buffer'
       do iconf=1,nconf
         token=upcase(trim(conftok(iconf)))
c inore other prefixes
         if (index(token,trim(upcase(prefix))).eq.1) then
           token=token(len_trim(prefix)+1:)
           iotmp=1
           if      (trim(token).eq.upcase('U_col')) then
             read(confval(iconf),*,iostat=iotmp) col_f(ux)
           else if (trim(token).eq.upcase('V_col')) then
             read(confval(iconf),*,iostat=iotmp) col_f(uy)
           else if (trim(token).eq.upcase('W_col')) then
             read(confval(iconf),*,iostat=iotmp) col_f(uz)
           else if (trim(token).eq.upcase('CO2_col')) then
             read(confval(iconf),*,iostat=iotmp) col_f(co2)
           else if (trim(token).eq.upcase('Humidity_col')) then
             read(confval(iconf),*,iostat=iotmp) col_f(h2o)
           else if (trim(token).eq.upcase('Tsonic_col')) then
             read(confval(iconf),*,iostat=iotmp) col_f(ts)
           else if (trim(token).eq.upcase('Press_col')) then
             read(confval(iconf),*,iostat=iotmp) col_f(pres)
           else if (trim(token).eq.upcase('diag_col')) then
             read(confval(iconf),*,iostat=iotmp) col_f(diag_csat)
           else if (trim(token).eq.upcase('agc_col')) then
             read(confval(iconf),*,iostat=iotmp) col_f(diag_irga)
           else
             write(*,*) 'WARNING: unkown token ',trim(conftok(iconf))
           endif
           if (iotmp.ne.0) then
             write(*,*) 'ERROR in numeric value assigned to ',
     &                  trim(token),': ',trim(confval(iconf))
             STOP
           endif
         endif
       enddo
c selcted source: file
      else
       filename=trim(path)//'/'//trim(fccfile)
       open (fccfid,file=filename,status='old',iostat=iostat)
c if found use file else use defaults
       if (iostat.eq.0) then
        print *,'using fast data format file ',trim(fccfile)
        do while (iostat.eq.0)
          read (fccfid,'(a)',iostat=iostat) iline
c ignore empty lines
          if (iline.eq.''.or.iostat.lt.0) cycle
c remove double spaces
          do while (index(trim(iline),'  ').gt.0)
            iline(index(trim(iline),'  '):len_trim(iline))
     &        =iline(index(trim(iline),'  ')+1:len_trim(iline))//'<'
          enddo
c remove spaces next to "="
          do while (index(trim(iline),'= ').gt.0)
            iline(index(trim(iline),'= ')+1:len_trim(iline))
     &        =iline(index(trim(iline),'= ')+2:len_trim(iline))//' '
          enddo
          do while (index(trim(iline),' =').gt.0)
            iline(index(trim(iline),' ='):len_trim(iline))
     &        =iline(index(trim(iline),' =')+1:len_trim(iline))//' '
          enddo
          iline=trim(iline)//' EOL'
!           print *,trim(iline)
c read data from linea
          ic=index(iline,'col_num=')
          iv=index(iline,'var_name=')
          iu=index(iline,'units=')
          if (min(ic,iv,iu).eq.0) cycle
          il=len_trim(iline)
!           print *,iline(ic+8:ic-1+index(iline(ic:il),' ')),'->'
!      &           ,iline(iv+9:iv-1+index(iline(iv:il),' '))
          read (iline(ic+8:ic-1+index(iline(ic:il),' ')),*)     vc
          read (iline(iv+9:iv-1+index(iline(iv:il),' ')),'(a)') vn
          read (iline(iu+6:iu-1+index(iline(iu:il),' ')),'(a)') vu
c remove quotes
          do while (index(vn,'"').gt.0)
            vn(index(trim(vn),'"'):len_trim(vn))
     &        =vn(index(trim(vn),'"')+1:len_trim(vn))//' '
          enddo
          do while (index(vu,'"').gt.0)
            vu(index(trim(vu),'"'):len_trim(vu))
     &        =vu(index(trim(vu),'"')+1:len_trim(vu))//' '
          enddo
c find columns
          do ii=1,9
            if (trim(vn).eq.trim(varnamf(ii))) then
              col_f(ii)=vc-3  ! for compatibilty with csi2ncdf !!
!               print *,col_f(ii),' -> ',trim(varnamf(ii))
            endif
          enddo
        enddo
       else
!         col_f(ux)=3
!         col_f(uy)=4
!         col_f(uz)=5
!         col_f(co2)=6
!         col_f(h2o)=7
!         col_f(ts)=8
!         col_f(pres)=9
!         col_f(diag_csat)=10
!         col_f(diag_irga)=-1
!         print *,'using fast data column defaults'
        print *,'ERROR: opening fast data column file',trim(filename)
        stop
       endif
      endif
      print *,'fast column order:'
      do ii=1,9
        print *,col_f(ii),' -> ',trim(varnamf(ii))
      enddo
!       print *,col_f
      close(fccfid)
      end subroutine
c----------------------------------------------------------------------
      subroutine slow_columns (sccfile,path,prefix)
c
c     parse csi2ncdf fomat description
c
      implicit none
      character (len=*) :: sccfile,path,prefix
      character (len=1024) :: iline,filename
      character (len=32) :: vn,vu
      integer :: vc,ic,iv,il,ii,iu
c reset columns
      col_s=-1
c select source: buffer or file
      if (sccfile.eq.'-') then
       print *,'reading slow data format from command buffer'
       do iconf=1,nconf
         token=upcase(trim(conftok(iconf)))
c inore other prefixes
         if (index(token,trim(upcase(prefix))).eq.1) then
           token=token(len_trim(prefix)+1:)
           iotmp=1
           if (trim(token).eq.upcase('Tref_col')) then
             read(confval(iconf),*,iostat=iotmp) col_s(stc)
           else if (trim(token).eq.upcase('RelHum_col')) then
             read(confval(iconf),*,iostat=iotmp) col_s(srh)
           else if (trim(token).eq.upcase('Pref_col')) then
             read(confval(iconf),*,iostat=iotmp) col_s(spp)
           else
             write(*,*) 'WARNING: unkown token ',trim(conftok(iconf))
           endif
           if (iotmp.ne.0) then
             write(*,*) 'ERROR in numeric value assigned to ',
     &                  trim(token),': ',trim(confval(iconf))
             STOP
           endif
         endif
       enddo
c selcted source: file
      else
       filename=trim(path)//'/'//trim(sccfile)
       open (sccfid,file=trim(filename),status='old',iostat=iostat)
c if found use file else use defaults
       if (iostat.eq.0) then
        print *,'using slow data conf file ',trim(sccfile)
        do while (iostat.eq.0)
          read (sccfid,'(a)',iostat=iostat) iline
c remove double spaces
          do while (index(trim(iline),'  ').gt.0)
            iline(index(trim(iline),'  '):len_trim(iline))
     &        =iline(index(trim(iline),'  ')+1:len_trim(iline))//'<'
          enddo
c remove spaces next to "="
          do while (index(trim(iline),'= ').gt.0)
            iline(index(trim(iline),'= ')+1:len_trim(iline))
     &        =iline(index(trim(iline),'= ')+2:len_trim(iline))//' '
          enddo
          do while (index(trim(iline),' =').gt.0)
            iline(index(trim(iline),' ='):len_trim(iline))
     &        =iline(index(trim(iline),' =')+1:len_trim(iline))//' '
          enddo
          iline=trim(iline)//' EOL'
!           print *,trim(iline)
c read data from linea
          ic=index(iline,'col_num=')
          iv=index(iline,'var_name=')
          iu=index(iline,'units=')
          if (min(ic,iv,iu).eq.0) cycle
          il=len_trim(iline)
!           print *,iline(ic+8:ic-1+index(iline(ic:il),' ')),'->'
!      &           ,iline(iv+9:iv-1+index(iline(iv:il),' '))
          read (iline(ic+8:ic-1+index(iline(ic:il),' ')),*)     vc
          read (iline(iv+9:iv-1+index(iline(iv:il),' ')),'(a)') vn
          read (iline(iu+6:iu-1+index(iline(iu:il),' ')),'(a)') vu
c remove quotes
          do while (index(vn,'"').gt.0)
            vn(index(trim(vn),'"'):len_trim(vn))
     &        =vn(index(trim(vn),'"')+1:len_trim(vn))//' '
          enddo
          do while (index(vu,'"').gt.0)
            vu(index(trim(vu),'"'):len_trim(vu))
     &        =vu(index(trim(vu),'"')+1:len_trim(vu))//' '
          enddo
c find columns
          do ii=1,3
            if (trim(vn).eq.trim(varnams(ii))) then
              col_s(ii)=vc-3  ! for compatibilty with csi2ncdf !!
              print *,col_s(ii),' -> ',trim(varnams(ii))
            endif
          enddo
        enddo
       else
!         col_s(stc)=3
!         col_s(srh)=4
!         col_s(spp)=6
!         print *,'using slow data column defaults'
        print *,'ERROR: opening slow data column file',trim(filename)
        stop
       endif
      endif
      print *,'slow column order:'
      do ii=1,3
        print *,col_s(ii),' -> ',trim(varnams(ii))
      enddo
!       print *,col_s
      close(sccfid)
      end subroutine
c----------------------------------------------------------------------
      end program
