!**********************************************************************
!
PROGRAM ec_pre
!
! Code converted using TO_F90 by Alan Miller
! Date: 2016-03-22  Time: 17:17:40
!
!**********************************************************************

use ec_common
use ec_nan
use ec_datetime
use ec_qcvm
use ec_qcext
use netcdf
use omp_lib

IMPLICIT NONE


!INTEGER, PARAMETER :: nthreads=1
!real    1m34.946s
!user    1m39.798s
!sys     0m0.583s
INTEGER, PARAMETER :: nthreads=0

! general array sizes (with default)
INTEGER  :: mxrec=720000

! variables
DOUBLE PRECISION, allocatable :: clock(:)
INTEGER*8 :: timi,timf,time ,invtime(2)
INTEGER*8,allocatable :: iftime(:,:)  &
    ,istime(:,:) ,ectime(:), ofidx(:)
INTEGER  :: i,j,n,ii,ptr,iv,it ,dimid  &
    ,despike ,fwsub  &
    ,iarg ,ilin  &
    ,ifil  &
    ,intv ,avi  &
    ,clid ,col_f(9),col_s(3) &
    ,csatmask,irgamask  &
    ,flag(nval,ntst) ,i1,i2  &
    ,IOSTAT ,iotmp  &
    ,ntc,nrh,npp ,iconf  &
    ,nbuf ,invarr(7,2)  &
    ,iof,icol ,l1,l2,lf  &
    ,mader ,narg  &
    ,ncid ,tmparr(7)  &
    ,nif,nis,nof ,ninv  &
    ,nodat  &
    ,spfill ,spco  &
    ,STATUS ,varid(12)  &
    ,widampres,widdropout,wid
INTEGER :: v,irat
INTEGER :: cfgfid,flgfid,inffid,intfid,toafid
INTEGER, allocatable :: ifidx(:)  &
    ,isidx(:) ,csat(:),irga(:)  &
    ,irec(:)
REAL  ::    agc,agclimit ,bettol,betdet  &
    ,chr_u,chr_w,chr_t,chrh2o,chrco2,chrpres,chrcr ,cotlimit  &
    ,dt ,est,e  &
    ,freq ,fwlim1,fwlim2  &
    ,limrrfl,limrrfh,limrtcl,limrtch,limrppl,limrpph  &
    ,limu,limw,limtl,limth,limql,limqh,limcl,limch ,madth,madcr  &
    ,mrate(nval) ,maxcon1,maxcon2  &
    ,minred,maxrn ,maxskew(2),maxkurt(2),minkurt(2)  &
    ,msurv1,msurv2 ,mxem  &
    ,outnan ,partmp(4)  &
    ,pp,rh,tc ,posson(3),poshyg(3),posco2(3)  &
    ,qm(nval,nqm) ,spth,spin,spcr  &
    ,surv ,uyaw,xyaw  &
    ,value ,vstlim  &
    ,ftmin1,ftmin2 &
    ,ratio,meanratio
REAL  :: rho,t_pp
REAL, allocatable :: ec(:,:)  &
    ,s_pp(:),s_qf(:),s_tc(:) ,nctime(:,:)  &
    ,tmpec(:)
REAL, allocatable :: qec(:),hdi(:),ppm(:)
LOGICAL :: any_set ,bad_remove  &
    ,bad_interpol ,flag_camp_ex  &
    ,flag_camp_none ,disable(ntst)  &
    ,isif ,isis  &
    ,lwrh,lwtc,lwpp ,ncout  &
    ,flag_irga_est ,flag_irga_none  &
    ,toaout ,openfile
LOGICAL, allocatable :: srt(:)
LOGICAL, allocatable :: ch(:,:),mask(:)
CHARACTER (LEN=22):: cverb,dati,datf,datstr
CHARACTER (LEN=32):: varnamf(9),varnams(3),token,timevar(4)
CHARACTER (LEN=32):: varunit(9),timeunit(4)
CHARACTER (LEN=255):: FMT
CHARACTER (LEN=512),allocatable:: ifname(:),isname(:)
CHARACTER (LEN=512),allocatable:: tmparg(:)
CHARACTER (LEN=512),allocatable:: ofname(:),ofcopy(:)
CHARACTER (LEN=512):: oftmp,ofini,flgname,intname
CHARACTER (LEN=512):: string,cfield
CHARACTER (LEN=512):: sonname,coupname,hygname,co2name
CHARACTER (LEN=512):: qcconf,ecconf,fcconf,scconf,mainconf
CHARACTER (LEN=512):: prefs(8),files(8)
CHARACTER (LEN=512):: ipath,dpath,ppath,opath
CHARACTER (LEN=1024):: line,tail,outstr,tmpstr

! say hello

CALL log_info('')
CALL log_info('EC_PRE: EC-Pack preprocessing, Version '//version)
CALL log_info('(c) 2010-2016 Clemens Druee, Umweltmeteorologie, Uni Trier')
CALL log_info('')

CALL buf2conf(defaultconf,ndefault,defaulttok,defaultstor)

ipath=''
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

! parse command line
narg=iargc()
nif=0
nis=0
avi=1800
dati='1970/01/01'
datf='1970/01/01'
dpath=''
IF (narg == 0) THEN
  ! show help
  CALL usage()
ELSE
  isif=.false.
  isis=.false.
  mainconf=''
  allocate(tmparg(narg))
  ! read command line options
  iarg=1
  DO WHILE (iarg .LE. narg)
    CALL getarg(iarg,line)
    CALL log_debug(istr(narg)//' '//istr(iarg)//' '//trim(line))
    ! is agrument a switch?
    IF (line(1:1) == '-') THEN
      isif=.false.
      isis=.false.
      ! get help
      IF (INDEX(line,'h') .GT. 0) THEN
        CALL usage
      END IF
      ! set verbosity
      IF (INDEX(line,'v') .GT. 0) THEN
        iarg=iarg+1
        CALL getarg(iarg,cverb)
        READ(cverb,*,IOSTAT=IOSTAT) verb
        CALL log_debug('set logging level to '//istr(verb))
      END IF
      IF (INDEX(line,'a') .GT. 0) THEN
        iarg=iarg+1
        CALL getarg(iarg,line)
        READ (line,*) avi
        CALL log_debug('set averaging interval to '//istr(avi)//'s')
      ELSE IF (INDEX(line,'b') .GT. 0) THEN
        iarg=iarg+1
        CALL getarg(iarg,dati)
        CALL log_debug('set start time to '//trim(dati))
      ELSE IF (INDEX(line,'e') .GT. 0) THEN
        iarg=iarg+1
        CALL getarg(iarg,datf)
        CALL log_debug('set end time to '//trim(datf))
      ELSE IF (INDEX(line,'f') .GT. 0) THEN
        isif=.true.
        CALL log_debug('start reading fast data file names')
      ELSE IF (INDEX(line,'o') .GT. 0) THEN
        iarg=iarg+1
        CALL getarg(iarg,dpath)
        IF (dpath(len_trim(dpath):len_trim(dpath)) == '/') THEN
          dpath=dpath(1:len_trim(dpath)-1)
        END IF
        CALL log_debug('set interemdiate data path to '//trim(dpath))
      ELSE IF (INDEX(line,'s')  .GT. 0) THEN
        isis=.true.
        CALL log_debug('start reading slow data file names')
      ENDIF
    ELSE IF (isif) THEN
      IF (nif.GT.0) THEN
        tmparg(1:nif)=ifname(1:nif)
        deallocate(ifname)
      ENDIF
      allocate(ifname(nif+1))
      IF (nif.GT.0) THEN
        ifname(1:nif)=tmparg(1:nif)
      ENDIF
      ifname(nif+1)=trim(line)
      nif=nif+1
      CALL log_debug('add fast data file name '//trim(ifname(nif)))
    ELSE IF (isis) THEN
      IF (nis.GT.0) THEN
        tmparg(1:nis)=isname(1:nis)
        deallocate(isname)
      ENDIF
      allocate(isname(nis+1))
      IF (nis.GT.0) THEN
        isname(1:nis)=tmparg(1:nis)
      ENDIF
      isname(nis+1)=trim(line)
      nis=nis+1
      CALL log_debug('add slow data file name '//trim(isname(nis)))
    ELSE
      IF (mainconf == '') THEN
        CALL getarg(iarg,mainconf)
        CALL log_debug('read main configuration from'//trim(mainconf))
      ELSE
        CALL log_error('multiple configuration files given')
        STOP
      ENDIF
    END IF
    iarg=iarg+1
  END DO
END IF
!     look at the clock
CALL log_verbose('started at '//ctime(INT(time8())))

! default settings

DATA varunit /'m/s','m/s','m/s','mg/m^3','g/m^3','C','kPa' ,'-','-'/
DATA varnamf /'Ux','Uy','Uz','co2','h2o','Ts','press'  &
    ,'diag_csat','diag_irga'/
DATA varnams /'BP_mbar','RH','AirTC'/
DATA varunit /'m/s','m/s','m/s','mg/m^3','g/m^3','C','kPa' ,'-','-'/
DATA timevar /'year','doy','hour_min','sec'/
DATA timeunit /'-','-','-','-'/

! date format:  "yyyy/mm/dd-hh:mm:ss.ss"



! read ec-pack main config file
IF (mainconf == '') THEN
  CALL log_error('ERROR: no configuration file given')
  STOP
ELSE IF (mainconf == '-') THEN
  CALL log_verbose('read main configuration from stdin')
  ! File name "-" means read stdin
  cfgfid=5
ELSE
  CALL log_verbose('read main configuration file')
  ! open File
  CALL get_lun(cfgfid)
  OPEN (cfgfid,file=trim(mainconf),status='old')
ENDIF
CALL file2buf(cfgfid,confbuf)
IF (cfgfid.NE.5) THEN
  ! close File
  CLOSE (cfgfid)
ENDIF
CALL log_debug('read '//str(len_trim(confbuf))//' bytes into buffer')
CALL buf2conf(confbuf,nconf,conftok,confstor) ! => nconf,conftok,confstor
!CALL mergeconf(nconf,conftok,confval,ndefault,defaulttok,defaultval)
CALL log_verbose('... done')

DO iconf = 1,nconf
! interpret data
  token=upcase(trim(conftok(iconf)))
  string=getconf(token,nconf,conftok,confstor)
! paths
  IF (trim(token) == upcase('OutDir')) THEN
    opath=unquote(string)
    IF (opath(len_trim(opath):len_trim(opath)) == '/') THEN
      opath=opath(1:len_trim(opath)-1)
    END IF
    CALL log_info('output path        :'//trim(opath))
  ELSE IF (trim(token) == upcase('DatDir')) THEN
    IF (dpath=='') THEN
      dpath=unquote(string)
      IF (dpath(len_trim(dpath):len_trim(dpath)) == '/') THEN
        dpath=dpath(1:len_trim(dpath)-1)
      END IF
    ELSE
      CALL log_verbose('DataDir from command line '// &
                              'overrides config file' )
      CALL log_verbose('intermd.data path:'//trim(dpath))
    ENDIF
  ELSE IF (trim(token) == upcase('Parmdir')) THEN
    ppath=unquote(string)
    IF (ppath(len_trim(ppath):len_trim(ppath)) == '/') THEN
      ppath=ppath(1:len_trim(ppath)-1)
    END IF
    CALL log_verbose('param. path        :'//trim(ppath))
  ELSE IF (trim(token) == upcase('ParmName')) THEN
    ecconf=unquote(string)
    CALL log_verbose('ECPACK param  file :'//trim(ecconf))
  ELSE IF (trim(token) == upcase('InterName')) THEN
    intname=unquote(string)
    CALL log_verbose('interval file      :'//trim(intname))
  ELSE IF (trim(token) == upcase('FlagsNamePre')) THEN
    flgname=unquote(string)
    CALL log_verbose('preproc. flags file:'//trim(flgname))
  ELSE IF (trim(token) == upcase('SonName')) THEN
    sonname=unquote(string)
    CALL log_verbose('sonic      calibration  :'//trim(sonname))
  ELSE IF (trim(token) == upcase('CoupName')) THEN
    coupname=unquote(string)
    CALL log_verbose('thcouple.  calibration  :'//trim(coupname))
  ELSE IF (trim(token) == upcase('HygName')) THEN
    hygname=unquote(string)
    CALL log_verbose('hygrometer calibration  :'//trim(hygname))
  ELSE IF (trim(token) == upcase('CO2Name')) THEN
    co2name=unquote(string)
    CALL log_verbose('co2 probe  calibration  :'//trim(co2name))
! variable names
  ELSE IF (trim(token) == upcase('U_var')) THEN
    varnamf(ux)=trim(unquote(string))
  ELSE IF (trim(token) == upcase('V_var')) THEN
    varnamf(uy)=trim(unquote(string))
  ELSE IF (trim(token) == upcase('W_var')) THEN
    varnamf(uz)=trim(unquote(string))
  ELSE IF (trim(token) == upcase('CO2_var')) THEN
    varnamf(co2)=trim(unquote(string))
  ELSE IF (trim(token) == upcase('Humidity_var')) THEN
    varnamf(h2o)=trim(unquote(string))
  ELSE IF (trim(token) == upcase('Tsonic_var')) THEN
    varnamf(ts)=trim(unquote(string))
  ELSE IF (trim(token) == upcase('diag_var')) THEN
    varnamf(diag_csat)=trim(unquote(string))
  ELSE IF (trim(token) == upcase('Doy_var')) THEN
    timevar(2)=trim(unquote(string))
  ELSE IF (trim(token) == upcase('Hourmin_var')) THEN
    timevar(3)=trim(unquote(string))
  ELSE IF (trim(token) == upcase('sec_var')) THEN
    timevar(4)=trim(unquote(string))
! data frequency
  ELSE IF (trim(token) == upcase('Par.FREQ')) THEN
    line=trim(unquote(string))
    READ(line,*) freq
! extensions
  ELSE IF (trim(token) == upcase('RawDir')) THEN
    ipath=unquote(string)
    IF (ipath(len_trim(ipath):len_trim(ipath)) == '/') THEN
      ipath=ipath(1:len_trim(ipath)-1)
    END IF
    CALL log_info('input path         :'//trim(ipath))
  ELSE IF (trim(token) == upcase('RawFastData')) THEN
    IF (nif.EQ.0) THEN
      line=unquote(string)
  !         two passes 0=count names; 1= read names
      DO ii=0,1
        IF (ii == 1) allocate(ifname(nif))
        tail=line
        nif=0
        i=0
        DO WHILE (i < len_trim(tail))
          IF (INDEX(trim(tail),' ') == 1) THEN
            i=i+1
          ELSE
            nif=nif+1
            j=INDEX(trim(tail),' ')
            IF (j > 0) THEN
              i=j-1
            ELSE
              i=len_trim(tail)
            END IF
            IF(ii == 1) ifname(nif)=tail(1:i)
            IF (i < len_trim(tail)) THEN
              tail=tail(i+1:)
            ELSE
              tail=''
            END IF
          END IF
        END DO
      END DO
    ELSE
      CALL log_verbose('RawFastData from command line '// &
                              'overrides config file')
    ENDIF
  ELSE IF (trim(token) == upcase('RawFastFormat')) THEN
    fcconf=unquote(string)
  ELSE IF (trim(token) == upcase('RawSlowData')) THEN
    IF(nis.eq.0) THEN
      line=unquote(string)
  !         two passes 0=count names; 1= read names
      DO ii=0,1
        IF (ii == 1) allocate(isname(nis))
        tail=line
        nis=0
        i=0
        DO WHILE (i < len_trim(tail))
          IF (INDEX(trim(tail),' ') == 1) THEN
            i=i+1
          ELSE
            nis=nis+1
            j=INDEX(trim(tail),' ')
            IF (j > 0) THEN
              i=j-1
            ELSE
              i=len_trim(tail)
            END IF
            IF(ii == 1) isname(nis)=tail(1:i)
            IF (i < len_trim(tail)) THEN
              tail=tail(i+1:)
            ELSE
              tail=''
            END IF
          END IF
        END DO
      END DO
  !         read file names
      allocate(isname(nis))
      tail=line
      i=0
      DO WHILE (i < len_trim(tail))
        IF (INDEX(trim(tail),' ') == 1) THEN
          i=i+1
        ELSE
          nis=nis+1
          j=INDEX(trim(tail),' ')
          IF (j > 0) THEN
            i=j-1
          ELSE
            i=len_trim(tail)
          END IF
          isname(nis)=tail(1:i)
          IF (i < len_trim(tail)) THEN
            tail=tail(i+1:)
          ELSE
            tail=''
          END IF
        END IF
      END DO
    ELSE
      CALL log_verbose('RawSlowData from command line '// &
                              'overrides config file')
    ENDIF
  ELSE IF (trim(token) == upcase('RawSlowFormat')) THEN
    scconf=unquote(string)
  ELSE IF (trim(token) == upcase('Press_var')) THEN
    varnamf(pres)=trim(unquote(string))
  ELSE IF (trim(token) == upcase('agc_var')) THEN
    varnamf(diag_irga)=trim(unquote(string))
  ELSE IF (trim(token) == upcase('Press_ref')) THEN
    varnams(spp)=trim(unquote(string))
  ELSE IF (trim(token) == upcase('RelHum_ref')) THEN
    varnams(srh)=trim(unquote(string))
  ELSE IF (trim(token) == upcase('Temp_ref')) THEN
    varnams(stc)=trim(unquote(string))
  ELSE IF (trim(token) == upcase('DateBegin')) THEN
    IF (dati=='1970/01/01') THEN
      dati=unquote(string)
    ELSE
      CALL log_verbose('DateBegin from command line '// &
                              'override config file')
    ENDIF

  ELSE IF (trim(token) == upcase('DateEnd')) THEN
    IF (datf=='1970/01/01') THEN
      datf=unquote(string)
    ELSE
      CALL log_verbose('DateEnd from command line '// &
                              'override config file')
    ENDIF
  ELSE IF (trim(token) == upcase('AvgInterval')) THEN
    IF (avi.eq.0) THEN
      line=unquote(string)
      READ (line(1:len_trim(line)),*) avi
    ELSE
      CALL log_verbose('AvgInterval from command line '// &
                              'overrides config file')
    ENDIF
  ELSE IF (trim(token) == upcase('QCConf')) THEN
    qcconf=unquote(string)
  ELSE IF (trim(token) == upcase('PreOutFormat')) THEN
    ncout=.false.
    toaout=.false.
    IF (INDEX(unquote(string),'NetCDF') > 0) THEN
      ncout=.true.
      CALL log_verbose('selected despiked output format: NetCDF')
    END IF
    IF (INDEX(unquote(string),'TOA5') > 0) THEN
      toaout=.true.
      CALL log_verbose('selected despiked output format: TOA5')
    END IF
    IF (.NOT.ncout.AND..NOT.toaout) THEN
      CALL log_verbose('selected despiked output format: (none)')
    END IF
  ELSE IF (trim(token) == upcase('Despiking')) THEN
    IF (INDEX(unquote(string),'spk') > 0) THEN
      despike=spk
    ELSE IF (INDEX(unquote(string),'chr') > 0) THEN
      despike=chr
    ELSE IF (INDEX(unquote(string),'mad') > 0) THEN
      despike=mad
    ELSE
      despike=0
    END IF
    IF (despike /= 0) THEN
      CALL log_verbose('selected test for despiking :'//tst(despike))
    ELSE
      CALL log_verbose('selected test for despiking : (no despiking)')
    END IF
  ELSE IF (trim(token) == upcase('QCdisable')) THEN
    DO i=1,ntst
      IF (INDEX(trim(string),tst(i)) > 0) THEN
        disable(i)=.true.
        CALL log_verbose('disabled qc test '//tst(i))
      END IF
    END DO
  ELSE IF (trim(token) == upcase('Qflags')) THEN
    IF (INDEX(unquote(string),'noirga') > 0) THEN
      flag_irga_est=.true.
      CALL log_info('simulate missing IRGA diag word')
    END IF
    IF (INDEX(unquote(string),'Campbell') > 0) THEN
      flag_camp_ex=.true.
      CALL log_info('expect CSAT diag to be scrambled by Campbell')
    END IF
  END IF
END DO

! ckeck consistency (old-style cfg files OR prefix assignenments)

prefs = (/ sonprefix,coupprefix,hygprefix  &
    ,co2prefix,parprefix,qc_prefix,sccprefix,fccprefix /)
files = (/ sonname,coupname,hygname ,co2name,ecconf,qcconf,scconf,fcconf /)

DO i=1,size(prefs)
  any_set=.false.
  DO iconf=1,nconf
    token=upcase(trim(conftok(iconf)))
    IF (token(1:len_trim(prefs(i))) == upcase(prefs(i))) THEN
      any_set=.true.
    END IF
    IF (token(1:len_trim(prefs(i))) == upcase(prefs(i))  &
          .AND.files(i) /= '-') THEN
      CALL log_error('ERROR: found both: old-style config file'//  &
          trim(files(i))//' and assignments with prefix '//trim(prefs(i)))
      STOP
    END IF
  END DO
  IF (.NOT.any_set.AND.files(i) == '-') THEN
    IF (i == 1.OR.i == 2.OR.i == 3.OR.i == 4) THEN
      CALL log_critical('no calibration information given '//  &
          '(prefix '//trim(prefs(i))//')')
    ELSE IF (i == 5) THEN
      CALL log_critical('no ECPACK parameter given '//  &
          '(prefix '//trim(prefs(i))//')')
    ELSE IF (i == 6) THEN
      CALL log_warning('no processing parameter given '//  &
          '(prefix '//trim(prefs(i))//') assuming builtin defaults')
    ELSE IF (i == 7) THEN
      CALL log_critical('no slow-data input file format given '// &
          '(prefix '//trim(prefs(i))//')')
    ELSE IF (i == 7) THEN
      CALL log_critical('no fast-data input file format given '// &
          '(prefix '//trim(prefs(i))//')')
    ELSE
      CALL log_critical('no information given '// 'for prefix '//trim(prefs(i)))
    END IF
  END IF
END DO


! read command line arguments


! allocate fast-data arrays

mxrec=INT(REAL(avi)*freq)
allocate(clock(mxrec))
allocate(csat(mxrec))
allocate(irga(mxrec))
allocate(irec(mxrec))
allocate(ectime(mxrec))
allocate(ec(nval,mxrec))
allocate(mask(mxrec))
allocate(nctime(4,mxrec))
allocate(tmpec(mxrec))

allocate(qec(mxrec))
allocate(hdi(mxrec))
allocate(ppm(mxrec))
allocate(ch(nval,mxrec))

CALL log_info('data per averaging interval '//istr(mxrec))


! convert time strings and ajust to even interval boundaries

CALL log_debug(dati)
timi=str2time(dati)
IF (MOD(timi,avi*1000) > 0) THEN
  timi=timi-MOD(timi,avi*1000)+avi*1000
END IF
CALL log_debug(datf)
timf=str2time(datf)
timf=timf-MOD(timf,avi*1000)
IF (timi == timf) THEN
  CALL log_info('processing data from (auto-detect interval)')
ELSE IF (timi > timf) THEN
  CALL log_error('ERROR: begining time ('//timestr(timi)//  &
      ') is after ending time ('//timestr(timf)//')')
  STOP
ELSE
  CALL log_info('processing data from '//timestr(timi)//' to '//timestr(timf))
END IF

! adjust paths

IF (len_trim(dpath) == 0) dpath='.'
IF (len_trim(opath) == 0) opath='.'
IF (len_trim(ppath) == 0) ppath='.'
IF (len_trim(ipath) == 0) ipath='.'
IF (direxist(dpath,.true.).AND.direxist(opath,.true.)) THEN
  CALL log_verbose('output directories present:')
  CALL log_verbose('  '//trim(dpath))
  CALL log_verbose('  '//trim(opath))
END IF

! quality check configuartion

CALL preconfig(trim(qcconf),trim(ppath),qc_prefix)

! allocate variables and construct full input file names

allocate(ifidx(1:nif))
allocate(iftime(nif,2))
DO ifil=1,nif
  ifname(ifil)=trim(ipath)//'/'//trim(ifname(ifil))
END DO
allocate(isidx(1:nis))
allocate(istime(nis,2))
DO ifil=1,nis
  isname(ifil)=trim(ipath)//'/'//trim(isname(ifil))
END DO
allocate(srt(1:MAX(nis,nif)))

! get sensor positions from calfiles

CALL getcalconfig(sonname,ppath,nconf,conftok,confstor,sonprefix,'QQX',posson(1))
CALL getcalconfig(sonname,ppath,nconf,conftok,confstor,sonprefix,'QQY',posson(2))
CALL getcalconfig(sonname,ppath,nconf,conftok,confstor,sonprefix,'QQZ',posson(3))
WRITE (tmpstr,'(a,3(x,f8.3))') 'anemometer position:',(posson(i),i=1,3)
CALL log_verbose(tmpstr)
CALL getcalconfig(sonname,ppath,nconf,conftok,confstor,sonprefix,'QQYaw',uyaw)
WRITE (tmpstr,'(a,3(x,f8.3))') 'anemometer yaw angl:',uyaw
CALL log_verbose(tmpstr)
CALL getcalconfig(hygname,ppath,nconf,conftok,confstor,hygprefix,'QQX',poshyg(1))
CALL getcalconfig(hygname,ppath,nconf,conftok,confstor,hygprefix,'QQY',poshyg(2))
CALL getcalconfig(hygname,ppath,nconf,conftok,confstor,hygprefix,'QQZ',poshyg(3))
WRITE (tmpstr,'(a,3(x,f8.3))') 'hygrometer position:',(poshyg(i),i=1,3)
CALL log_verbose(tmpstr)
CALL getcalconfig(co2name,ppath,nconf,conftok,confstor,co2prefix,'QQX',posco2(1))
CALL getcalconfig(co2name,ppath,nconf,conftok,confstor,co2prefix,'QQY',posco2(2))
CALL getcalconfig(co2name,ppath,nconf,conftok,confstor,co2prefix,'QQZ',posco2(3))
WRITE (tmpstr,'(a,3(x,f8.3))') 'co2 sensor position:',(posco2(i),i=1,3)
CALL log_verbose(tmpstr)

! slow data column  configuartion

col_s=-1
CALL slow_columns(trim(scconf),trim(ppath),trim(sccprefix))
IF (maxval(col_s).EQ.-1) THEN
  ! no slow infut files needed
  nis=0
ENDIF

! fast data column  configuartion

col_f=-1
CALL fast_columns(trim(fcconf),trim(ppath),trim(fccprefix))

! check some configuration errors

IF (MIN(col_f(ux),col_f(uy),col_f(uz)) <= 0) THEN
  WRITE (0,*) 'ERROR: less than three columns specified for wind'
  STOP
END IF
IF (col_f(co2) <= 0) THEN
  WRITE (0,*) 'WARNING: no column specified for CO2'
END IF
IF (col_f(h2o) <= 0) THEN
  WRITE (0,*) 'WARNING: no column specified for water vapor'
END IF
IF (col_f(ts) <= 0) THEN
  WRITE (0,*) 'WARNING: no column specified for T_sonic'
END IF
IF (col_f(diag_csat) <= 0) THEN
  WRITE (0,*) 'WARNING: no column specified for CSAT3 diganostics'
  flag_camp_none=.true.
END IF
IF (col_f(diag_irga) <= 0) THEN
  WRITE (0,*) 'WARNING: no column specified for irga diganostics'
  flag_irga_none=.true.
END IF
IF (col_s(spp) <= 0.AND.col_f(pres) <= 0) THEN
  WRITE (0,*) "ERROR: no pressure column specified at all"
  STOP
END IF

!     scan slow data input files

CALL log_info('scanning slow data input files')
istime=-1
IF (nis.GT.0) THEN
  DO ifil=1,nis
  !       access file, reset pointers and read first header line
    OPEN(insfid,FILE=isname(ifil),STATUS='old',IOSTAT=IOSTAT)
    ilin=1
    j=1
    READ (insfid,'(x,a4)',IOSTAT=IOSTAT) line
    IF (IOSTAT == 0.AND.line(1:4) == 'TOA5') THEN
      DO WHILE (IOSTAT == 0)
        READ (insfid,'(a)',IOSTAT=IOSTAT) line
        IF (IOSTAT == 0) THEN
          ilin=ilin+1
          i1=INDEX(line,'"')+1
          i2=INDEX(line(i1:),'"')
          IF (ilin > 4.AND.i2-i1 >= 4) THEN
            datstr=line(i1:i2)
            time=str2time(datstr)
            IF (j == 1) THEN
              istime(ifil,1)=time
              j=2
            ELSE
              istime(ifil,2)=time
            END IF
          END IF
        END IF
      END DO
      CALL log_verbose('  found file '//trim(FILE(isname(ifil))))
      CALL log_verbose('  ranges from '//timestr(istime(ifil,1))//  &
          ' to '//timestr(istime(ifil,2)))
    ELSE
      CALL log_warning('error opening '//trim(isname(ifil)))
    END IF
    CLOSE(insfid)
    CALL flush(6)
  END DO
END IF

!     scan fast data input files

CALL log_info('scanning fast data input files')
iftime=-1
!$OMP PARALLEL PRIVATE(inffid,iostat,ilin,j,line,i1,i2,datstr,time)
!$OMP DO
DO ifil=1,nif
!$OMP CRITICAL
  CALL get_lun(inffid)
  OPEN(inffid,FILE=ifname(ifil),STATUS='old',IOSTAT=IOSTAT)
!$OMP END CRITICAL
  IF (iostat .EQ. 0) THEN
    ilin=1
    j=1
    READ (inffid,'(x,a4)',IOSTAT=IOSTAT) line
    IF (IOSTAT == 0.AND.line == 'TOA5') THEN
      DO WHILE (IOSTAT == 0)
        READ (inffid,'(a)',IOSTAT=IOSTAT) line
        IF (IOSTAT == 0) THEN
          ilin=ilin+1
          i1=INDEX(line,'"')+1
          i2=INDEX(line(i1:),'"')
          IF (ilin > 4.AND.i2-i1 >= 4) THEN
            datstr=line(i1:i2)
            time=str2time(datstr)
            IF (j == 1) THEN
              iftime(ifil,1)=time
              j=2
            ELSE
              iftime(ifil,2)=time
            END IF
          END IF
        END IF
      END DO
      CALL log_verbose('  found file '//trim(FILE(ifname(ifil))))
      CALL log_verbose('  ranges from '//timestr(iftime(ifil,1))//  &
          ' to '//timestr(iftime(ifil,2)))
    ELSE
      CALL log_error('reading file'//trim(ifname(ifil)))
    END IF
    CLOSE(inffid)
  ELSE
    CALL log_error('opening file '//trim(ifname(ifil)))
  END IF
END DO
!$OMP END PARALLEL
CALL flush(6)

!     sort slow data input files

CALL log_info('sorting slow data input files')
srt=.true.
DO ifil=1,nis
  isidx(ifil)=minloc(istime(1:nis,1),1,srt(1:nis))
  srt(isidx(ifil))=.false.
END DO
WRITE (tmpstr,*) ifidx(1:nis)
CALL log_insane(trim(tmpstr))
i=0
DO ifil=1,nis-1
  IF (istime(isidx(ifil),2) > istime(isidx(ifil+1),1)) THEN
    CALL log_error ('files overlap: '//  &
        trim(FILE(isname(isidx(ifil))))//' and '// &
        trim(FILE(isname(isidx(ifil+1)))) )
    i=i+1
  END IF
  IF (istime(isidx(ifil+1),1)-istime(isidx(ifil),2) > 600000)THEN
    CALL log_warning ('more than 10min gap between:'// &
        trim(FILE(isname(isidx(ifil))))//' and '// &
        trim(FILE(isname(isidx(ifil+1)))) )
    i=i+1
  END IF
END DO
IF (i>1) THEN
  CALL log_debug ('  #  No from                to                  file')
  DO ifil=1,nis
    write (tmpstr,'(I3,X,I3,X,A19,X,A19,X,A)') &
          ifil,isidx(ifil),timestr(istime(isidx(ifil),1)), &
          timestr(istime(isidx(ifil),2)),FILE(isname(isidx(ifil)))
    CALL log_debug (trim(tmpstr))
  ENDDO
END IF


!     sort fast data input files

CALL log_info('sorting fast data input files')
srt=.true.
DO ifil=1,nif
  ifidx(ifil)=minloc(iftime(1:nif,1),1,srt(1:nif))
  srt(ifidx(ifil))=.false.
END DO
WRITE (tmpstr,*) ifidx(1:nif)
CALL log_insane('ifidx: '//trim(tmpstr))
i=0
DO ifil=1,nif-1
  IF (iftime(ifidx(ifil),2) > iftime(ifidx(ifil+1),1)) THEN
    WRITE (0,*) 'ERROR: files overlap:',  &
        trim(FILE(ifname(ifidx(ifil)))),' and ', trim(FILE(ifname(ifidx(ifil+1))))
    i=i+1
  END IF
  IF (iftime(ifidx(ifil+1),1)-iftime(ifidx(ifil),2) > 60000)THEN
    i=i+1
    WRITE (0,*) 'warning: more than 60s gap between:',  &
        trim(FILE(ifname(ifidx(ifil)))),' and ', trim(FILE(ifname(ifidx(ifil+1))))
  END IF
END DO
IF (i>1) THEN
  CALL log_debug ('  #  No from                to                  file')
  DO ifil=1,nif
    write (tmpstr,'(I3,X,I3,X,A19,X,A19,X,A)') &
          ifil,ifidx(ifil),timestr(iftime(ifidx(ifil),1)), &
          timestr(iftime(ifidx(ifil),2)),FILE(ifname(ifidx(ifil)))
    CALL log_debug (trim(tmpstr))
  ENDDO
END IF

!     auto-detect processing time range

IF (dati == datf) THEN
  timi=iftime(ifidx(1),1)
  dati=timestr(timi)
  timf=iftime(ifidx(nif),2)
  datf=timestr(timf)
  CALL log_info('auto-detected time range:'//dati//' to '//datf)
ELSE
  CALL log_info('auto-detection of time range declined')
  CALL log_info('time range to process:'//dati//' to '//datf)

END IF
CALL log_info('averaging interval: '//istr(avi)//'s')
CALL log_insane('timi-timf: '//i8str(timi)//'-'//i8str(timf))
ninv=INT((timf-timi)/(1000_8*int8(avi)))
CALL log_info('intervals to process: '//istr(ninv))

!     allocate slow-data arrays

allocate (s_pp(1:ninv))
allocate (s_qf(1:ninv))
allocate (s_tc(1:ninv))
s_pp=nan
s_qf=nan
s_tc=nan

!
!     output files
!
CALL log_debug('prepare output files')

!     allocate estimated-size array for output-file names
allocate (ofidx(1:ninv))
allocate (ofname(2+(ninv*avi)/86400))


! loop intervals
nof=0
DO intv = 1,ninv
  ! determine if interval requires a new output file:
  ! construct create name
  invtime(1)=timi+int8((intv-1)*avi)*int8(1000)
  invarr(:,1)=time2arr(invtime(1))
  WRITE (oftmp,'(a,''_'',I4,''_'',I2.2,''_''I2.2,'//  &
      '''_0000'')') trim(ofini),(invarr(j,1),j=1,3)
  ! search name in list of output files
  iof=0
  IF (nof > 0) THEN
    DO j=1,nof
      IF (INDEX(ofname(j),trim(oftmp)) > 0) iof=j
    END DO
  END IF
  IF (iof .EQ. 0) THEN
    ! new name -> append
    nof=nof+1
    iof=nof
    ! extend array if needed
    IF (nof > sizeof(ofname)) THEN
      allocate(ofcopy(nof))
      ofcopy(1:sizeof(ofname))=ofname
      deallocate(ofname)
      allocate(ofname(nof))
      ofname=ofcopy
      deallocate(ofcopy)
    END IF
    ! create new output file
    ofname(nof)=trim(oftmp)
    ! NetCDF output for despiked data
    IF (ncout) THEN
      nodat=1
!             ! create netCDF dataset: enter define mode
      STATUS=nf90_create(trim(dpath)//'/'//trim(ofname(iof))//'.nc' &
                         ,nf90_clobber,ncid)
      IF (STATUS /= nf90_noerr) CALL handle_err(STATUS)
!             ! define dimensions: from name and length
      STATUS=nf90_def_dim(ncid,'clock', nf90_unlimited, dimid)
      IF (STATUS /= nf90_noerr) CALL handle_err(STATUS)
!             ! define variables: from name, type, dims
!             ! assign attribute values
      DO icol=1,4
        STATUS=nf90_def_var(ncid,timevar(icol),nf90_float  &
            ,dimid,varid(icol))
        IF (STATUS /= nf90_noerr) CALL handle_err(STATUS)
        STATUS=nf90_put_att(ncid, varid(icol) ,'units',timeunit(icol))
        IF (STATUS /= nf90_noerr) CALL handle_err(STATUS)
      END DO
      DO icol=1,6
        STATUS=nf90_def_var(ncid,varnamf(icol),nf90_float  &
            ,dimid,varid(icol+4))
        IF (STATUS /= nf90_noerr) CALL handle_err(STATUS)
        STATUS=nf90_put_att(ncid, varid(icol+4) ,'units',varunit(icol))
        IF (STATUS /= nf90_noerr) CALL handle_err(STATUS)
      END DO
      IF (col_f(diag_csat) > 0) THEN
        STATUS=nf90_def_var(ncid,varnamf(diag_csat),nf90_float  &
            ,dimid,varid(11))
        IF (STATUS /= nf90_noerr) CALL handle_err(STATUS)
      END IF
      IF (col_f(diag_irga) > 0) THEN
        STATUS=nf90_def_var(ncid,varnamf(diag_irga),nf90_float  &
            ,dimid,varid(12))
        IF (STATUS /= nf90_noerr) CALL handle_err(STATUS)
      END IF
      STATUS=nf90_def_var(ncid,'clock',nf90_double ,dimid,clid)
      IF (STATUS /= nf90_noerr) CALL handle_err(STATUS)
!             ! end definitions: leave define mode
      STATUS=nf90_enddef(ncid)
      IF (STATUS /= nf90_noerr) CALL handle_err(STATUS)
    END IF ! (ncout)
    IF (toaout) THEN
      ! TOA5 output for despiked data
      CALL get_lun(toafid)
      OPEN(toafid,FILE=trim(dpath)//'/'//trim(ofname(iof))//'.toa5' &
           ,STATUS='replace')
      WRITE (toafid,'(a)') '"TOA5",,,,,,,'
      WRITE (toafid,'(a)') '"TIMESTAMP","RECORD","Ux","Uy","Uz"'//  &
          ',"co2","h2o","Ts","press"'// ',"diag_csat","diag_irga"'
      WRITE (toafid,'(a)') '"TS","RN","m/s","m/s","m/s"'//  &
          ',"mg/m^3","g/m^3","C","kPa"'// ',"unitless","unitless"'
      WRITE (toafid,'(a)') ' "","","Smp","Smp","Smp"'//  &
          ',"Smp","Smp","Smp","Smp"'// ',"Smp","Smp"'
      CLOSE (toafid)
    END IF ! (toaout)
    iof=nof
  END IF ! (iof == 0) ! new file
  ofidx(intv)=iof
END DO ! intv = 1,ninv

!
!     process slow data
!

IF (nis.GT.0) THEN
  CALL log_info('processing slow data')
  !     initialize
  ilin=0 ! line pointer
  ifil=1 ! file pointer
  intv=1 ! interval pointer
  invtime(1)=timi+(intv-1)*avi*1000
  invtime(2)=invtime(1)+avi*1000
  iof=0 ! current open file
  rh=0.; tc=0.; pp=0.
  nrh=0; ntc=0; npp=0
  lwrh=.true.;lwtc=.true.;lwpp=.true.
  !     loop intervals
  CALL log_insane('ifil'//istr(ifil)//'nis'//istr(nis)//'intv'//istr(intv)//'ninv'//istr(ninv))
  DO WHILE (ifil <= nis.AND.intv <= ninv)
    IF (ifil /= iof) THEN
      INQUIRE(insfid,OPENED=openfile)
      IF (openfile) CLOSE(insfid)
      OPEN(insfid,FILE=isname(isidx(ifil)),STATUS='old' ,IOSTAT=IOSTAT)
      CALL log_verbose('opened '//istr(ifil)//': '//trim(FILE(isname(isidx(ifil)))))
      iof=ifil
      ilin=0 ! line number
    END IF
    READ(insfid,'(a)',IOSTAT=IOSTAT) line
    ilin=ilin+1 ! advance line number
  !       read time
    i1=INDEX(line,'"')+1
    i2=INDEX(line(i1:),'"')
    IF (ilin <= 4.OR.i2-i1 < 4) THEN
      time=-999999999
    ELSE
      datstr=line(i1:i2)
      time=str2time(datstr)
    END IF
    IF (IOSTAT /= 0) THEN
  !         next file
      ifil=ifil+1 ! file pointer
    END IF
    IF ((IOSTAT == 0.AND.time > invtime(2)).OR.ifil > nis) THEN
  !         next interval reached or end of last file
  !         calculate means or error if column is specified but no data
      CALL log_insane('nrr'//istr(nrh)//'ntc'//istr(ntc)//'npp'//istr(npp))
      IF (nrh > 0) THEN
        rh=rh/REAL(nrh)
      ELSE
        IF (col_s(srh) > 0) THEN
          CALL log_verbose(timestr(invtime(2))//' no data (RelHum_col)')
        END IF
        rh=nan
      END IF
      IF (ntc > 0) THEN
        tc=tc/REAL(ntc)
      ELSE
        IF (col_s(stc) > 0) THEN
          CALL log_verbose(timestr(invtime(2))//' no data (Tref_col)')
        END IF
        tc=nan
      END IF
      s_tc(intv)=tc
      IF (npp > 0) THEN
        pp=pp/REAL(npp)
      ELSE
        IF (col_s(spp) > 0) THEN
          CALL log_verbose(timestr(invtime(2))//' no data (Pref_col)')
        END IF
        pp=nan
      END IF
      IF (notnan(pp)) THEN
        s_pp(intv)=pp*100.
      ELSE
        s_pp=nan
      ENDIF
      IF (notnan(s_pp(intv)).AND.notnan(s_tc(intv)).AND.notnan(rh)) THEN
        est=100.*6.112*EXP(17.62*s_tc(intv)/(243.12 + s_tc(intv)))
        e=est*rh/100.
        s_qf(intv)=0.622*e/s_pp(intv)
      ELSE
        s_qf(intv)=nan
      ENDIF
      CALL log_insane(istr(intv)//' s_pp='//rstr(s_pp(intv))//' est='//rstr(est) &
          //' e='//rstr(e)//' s_qf='//rstr(s_qf(intv)))
  !         increase counters and reset temp variables
      intv=intv+1 ! interval pointer
      invtime(1)=timi+int8((intv-1)*avi)*int8(1000)
      invtime(2)=invtime(1)+int8(avi)*int8(1000)
      rh=0.; tc=0.; pp=0.
      nrh=0; ntc=0; npp=0
      lwrh=.true.;lwtc=.true.;lwpp=.true.
    END IF

    IF (IOSTAT == 0.AND. time > invtime(1).AND.time <= invtime(2)) THEN
  !         break up line and use data
      line=trim(line)//','
      j=1
      DO WHILE (len_trim(line) > INDEX(line,','))
  !           identify data field #j in line
        j=j+1
        line=line((INDEX(line,',')+1):len_trim(line))
        i2=INDEX(line,',')
        IF (i2 == 0) THEN
          i2=len_trim(line)
        ELSE
          i2=i2-1
        END IF
        IF (INDEX(line(1:i2),'*') == 0 .AND.INDEX(line(1:i2),'INF') == 0  &
              .AND.INDEX(line(1:i2),'NAN') == 0) THEN
  !             convert only numeric values
          iotmp=0
          READ (line(1:i2),*,IOSTAT=iotmp) value
          IF (iotmp /= 0) THEN
            CALL log_verbose(datstr//': omitted non-numeric value '//line(1:i2))
          ELSE
            IF (j == col_s(srh)) THEN
              IF (value >= limrrfl.AND.value <= limrrfh) THEN
                rh=rh+value
                nrh=nrh+1
              ELSE
                IF (lwrh) THEN
                  CALL log_info(datstr//' ref out of range: relhum '//rstr(value))
                  lwrh=.false.
                END IF
              END IF
            END IF
            IF (j == col_s(stc)) THEN
              IF (value >= limrtcl.AND.value <= limrtch) THEN
                tc=tc+value
                ntc=ntc+1
              ELSE
                IF (lwtc) THEN
                  CALL log_info(datstr//' ref out of range: temp. '//rstr(value))
                  lwtc=.false.
                END IF
              END IF
            END IF
            IF (j == col_s(spp)) THEN
              IF (value >= limrppl.AND.value <= limrpph) THEN
                pp=pp+value
                npp=npp+1
              ELSE
                IF (lwpp) THEN
                  CALL log_info(datstr//' ref out of range: press '//rstr(value))
                  lwpp=.false.
                END IF
              END IF
            END IF
          END IF
        END IF
      END DO
    END IF
    CALL flush(6)
  END DO
  !     close last file
  INQUIRE(insfid,OPENED=openfile)
  IF (openfile) CLOSE(insfid)

ENDIF ! nis.gt.0

!     process fast data

CALL log_info('processing fast data')
!     initialize
CALL get_lun(intfid)
OPEN(intfid,FILE=trim(ppath)//'/'//trim(intname),STATUS='replace')
WRITE (intfid,'(999(x,a))') 'doy1 h1 m1 doy2 h2 m2', 'q p_pa ncfile imedfile'
CALL get_lun(flgfid)
OPEN(flgfid,FILE=trim(opath)//'/'//trim(flgname),STATUS='replace')
WRITE (flgfid,'(999(x,a))') 'doy1 h1 m1 doy2 h2 m2',  &
    ((val(iv)//'_'//tst(it),iv=1,nval),it=1,ntst),  &
    ((val(iv)//'_'//qmn(it),iv=1,nval),it=1,nqm)
!
! loop intervals
!
IF (nthreads .GT. 0) CALL OMP_SET_NUM_THREADS(nthreads)
!$OMP PARALLEL PRIVATE(agc,cfield,ch,clock,csat),&
!$OMP& PRIVATE(datstr,dt,ec,ectime,flag,hdi),&
!$OMP& PRIVATE(i1,i2,icol,ifil,ii,inffid),&
!$OMP& PRIVATE(intv,invarr,invtime,iostat),&
!$OMP& PRIVATE(irat,irec,irga,it,iv,j),&
!$OMP& PRIVATE(line,meanratio,mrate,n,nbuf,nctime,npp,time),&
!$OMP& PRIVATE(outstr,partmp,pp,ppm,ptr,qec,qm,ratio,rho,status,surv),&
!$OMP& PRIVATE(t_pp,tmparr,tmpec,toafid,v,value,wid)


CALL log_verbose('Threads running:'//istr(OMP_GET_NUM_THREADS()))


!$OMP DO ORDERED

DO intv = 1, ninv

!$OMP ORDERED

  invtime(1)=timi+int8((intv-1)*avi)*int8(1000)
  invtime(2)=invtime(1)+int8(avi)*int8(1000)
  invarr(:,1)=time2arr(invtime(1))
  invarr(:,2)=time2arr(invtime(2))
  nbuf=0 ! buffer counter
  ec=nan; ectime=0; csat=0; irga=0
  irec=0; flag=0; qm=nan
loop_ifil: DO ifil = 1, nif
    ! does it overlap interval #intv?
    IF (.NOT.(invtime(1) .LE. iftime(ifidx(ifil),2) .AND. &
              iftime(ifidx(ifil),1) .LE. invtime(2))) THEN
      ! no -> next file
      CYCLE loop_ifil
    ENDIF

!$OMP CRITICAL

    ! yes -> open it
    CALL get_lun(inffid)
    OPEN(inffid,FILE=ifname(ifidx(ifil)),STATUS='old', &
          ACTION='read',IOSTAT=iostat)
    IF (IOSTAT == 0) THEN ! open file error
      CALL log_verbose('opened '//istr(ifil)//': '//trim(FILE(ifname(ifidx(ifil)))))
      iostat=0
      DO WHILE (iostat == 0)
        READ(inffid,'(a)',IOSTAT=IOSTAT) line
        IF (IOSTAT == 0) THEN ! read error

          ! process new data line

          ! read time
          datstr=unquote(field(1,line))
          time=str2time(datstr)

          ! time in desired interval? (and skip header lines)
          IF ( time .GT. invtime(1) .AND. time .LE. invtime(2)) THEN
            ! check allocated memory
            IF (nbuf+1 > sizeof(ectime)) THEN
              CALL log_error('ERROR: more data than expected ! '//datstr)
              STOP
            END IF
            ! break up line and use data
            DO j=2,getnf(line)
              !   recognize values and NAN
              cfield=unquote(field(j,line))
              IF (INDEX(cfield,'*') /= 0  &
                  .OR.INDEX(cfield,'INF') /= 0  &
                  .OR.INDEX(cfield,'NAN') /= 0) THEN
                value=nan
              ELSE
                iotmp=0
                READ (cfield,*,IOSTAT=iotmp) value
                IF (iotmp /= 0) THEN
                  CALL log_verbose('unknown non-number (set to nan): '//trim(cfield))
                  value=nan
                END IF
              END IF
              !   put values into arrays
              IF (j == 2) irec(nbuf+1)=nint(value)
              DO icol=1,7
                IF (j == col_f(icol)) ec(icol,nbuf+1)=value
              END DO
              IF (j == col_f(diag_csat)) csat(nbuf+1)=nint(value)
              IF (j == col_f(diag_irga)) irga(nbuf+1)=nint(value)
            END DO
            ectime(nbuf+1)=time
            nbuf=nbuf+1
!!          ELSE
!!            CALL log_info('irgnore line: '//line(1:20)//' ...')
          END IF ! time ine desired interval
        END IF ! read error
      END DO
      CLOSE(inffid)
    ELSE
      CALL log_error('opening '//istr(ifil)//': '//trim(FILE(ifname(ifidx(ifil)))))
    END IF  ! open file error

!$OMP END CRITICAL

  END DO loop_ifil
  IF (nbuf > 0) THEN
    CALL log_info('=====> '//timestr(invtime(2))//': '//istr(nbuf)//' datapoints')
    ! replace slow values by fast values if missing
    IF (isnan(s_pp(intv)).OR.col_s(spp) < 0) THEN
      pp=0.
      npp=0
      DO n=1,nbuf
        IF (notnan(ec(pres,n))) THEN
          pp=pp+ec(pres,n)
          npp=npp+1
        END IF
      END DO
      IF (npp > 0) THEN
        pp=pp/REAL(npp)
        s_pp(intv)=1000.*pp  ! kPa -> Pa
      END IF
      CALL log_insane('replaced slow pressure'//rstr(s_pp(intv)))
    ENDIF
!
!     do quality control --------------------------------
!

    CALL log_verbose('processing')
    CALL log_verbose('nbuf='//istr(nbuf))

    ch=.false.
    ! conversions
    DO n=1,nbuf
    ! air pressure
      IF (notnan(ec(pres,n))) THEN
        t_pp=1000.*ec(pres,n)             ! kPa -> Pa
        CALL log_insane('using pressure: fast'//rstr(t_pp))
      ELSE IF (notnan(s_pp(intv))) THEN
        t_pp=s_pp(intv)                   ! in Pa
        CALL log_insane('using pressure: slow'//rstr(t_pp))
      ELSE
        t_pp=nan
        CALL log_insane('using pressure: nan'//rstr(t_pp))
      END IF
    ! dry air density
      IF (notnan(s_pp(intv)).AND.notnan(s_tc(intv))) THEN
        rho=s_pp(intv)/(287*(273.15+s_tc(intv))) ! p in Pa
        CALL log_insane('using temperature: slow'//rstr(rho))
      ELSE IF (notnan(s_pp(intv)).AND.notnan(ec(ts,n))) THEN
        rho=s_pp(intv)/(287*(273.15+ec(ts,n)))  ! p in Pa
        CALL log_insane('using temperature: fast'//rstr(rho))
      ELSE
        rho=nan
        CALL log_insane('using density: nan'//rstr(rho))
      END IF

    ! specific humidity
      IF (notnan(ec(h2o,n)).AND.notnan(rho)) THEN
        qec(n)=(ec(h2o,n)*0.001/rho)
        CALL log_insane('using h2o: fast'//rstr(qec(n)))
      ELSE
        qec(n)=nan
        CALL log_insane('using h2o: nan'//rstr(qec(n)))
      END IF
    ! specific co2 concentration
      IF (notnan(ec(co2,n)).AND.notnan(ec(ts,n))) THEN
        ppm(n)=(ec(co2,n)/44.)*8.314 *(ec(ts,n)+273.15)/(t_pp/1000.)
    !             c02/44 in g, pres in kPa (pa/1000)=> ppm in 10^-6 aka umol/mol
        CALL log_insane('using co2: fast'//rstr(ppm(n)))
      ELSE
        ppm(n)=nan
        CALL log_insane('using co2: nan'//rstr(ppm(n)))
      END IF
    END DO
    ! treat missing or scrambled diagnostics
    ii=0
    irat=0
    meanratio=0.
    DO n=1,nbuf
    !       move csat quality bits left
      IF (flag_camp_none) THEN
    !         pretend everything is normal
        csat(n)= 0 + MOD(nbuf,64)
      ELSE IF (flag_camp_ex) THEN
        IF (csat(n) <= 4096) THEN
          csat(n)=csat(n)*4096+MOD(nbuf,64)
        ELSE
          CALL log_error('CSAT3 flags NOT scrambled by the'//  &
              'example program, remove directive to unscramble')
          STOP
        END IF
      END IF
      IF (flag_irga_none) THEN
    !           pretend everything is normal
        irga(n)=249
      ELSE IF (flag_irga_est) THEN
    !         flag unrealitsic humidities
        IF (notnan(s_qf(intv)).AND.notnan(qec(n))) THEN
          ratio=qec(n)/s_qf(intv)
          meanratio=meanratio+ratio
          irat=irat+1
        ELSE
          ratio=nan
        END IF
        IF (isnan(ec(h2o,n)).OR.isnan(ec(co2,n)) .OR.(notnan(ratio)  &
              .AND.(ratio < 0.75.OR.ratio > 1.5))) THEN
    !            CALL log_info(rho,s_qf(k),q,pres(n),s_pp(k))
          irga(n)=0
          ii=ii+1
        ELSE
          irga(n)=240
        END IF
      END IF
    END DO
    IF (flag_irga_est) THEN
      IF (irat > 0) THEN
        meanratio=meanratio/REAL(irat)
      ELSE
        meanratio=0.
      END IF
      IF (ii > 0) THEN
        CALL log_verbose('mean q ratio '//rstr(meanratio)// &
                      '   '//istr(ii)//' irga flagged')
      END IF
    END IF

    ! remove flagged values and NANs

    !       csatmask=b'1111000000000000' ! bits that must me lo
    !       irgamask=b'11110000'         ! bits that must be hi
    !       agclimit=60.
    ! CSAT3
    mask=.FALSE.
    DO j=1,nbuf
    ! bad if one component or ts is nan or csat is flagged
      IF (isnan(ec(ux,j)).OR.isnan(ec(uy,j)).OR.isnan(ec(ux,j))  &
            .OR.isnan(ec(ts,j)).OR.IAND(csat(j),csatmask) > 0)THEN
        mask(j)=.TRUE.
      ENDIF
    ENDDO
    n=COUNT(mask)
    CALL fillnan(mask,ec(ux,:),nbuf,bad_remove,bad_interpol,spco,ii)
    ch(ux,:)=mask
    CALL fillnan(mask,ec(uy,:),nbuf,bad_remove,bad_interpol,spco,ii)
    ch(uy,:)=mask
    CALL fillnan(mask,ec(uz,:),nbuf,bad_remove,bad_interpol,spco,ii)
    ch(uz,:)=mask
    CALL fillnan(mask,ec(ts,:),nbuf,bad_remove,bad_interpol,spco,ii)
    ch(ts,:)=mask
    qm(ux:uz,qmnan)=REAL(ii)/REAL(nbuf)
    qm(ts,qmnan)   =REAL(ii)/REAL(nbuf)
    IF (n > 0) THEN
      CALL log_verbose('bad values CSAT :'//istr(n)//' removed:'//istr(n-ii))
    ENDIF
    !
    !     LICOR
    !
    mask=.FALSE.
    DO j=1,nbuf
    ! bad if one gas is nan or agc is elevated or licor is flagged
      agc=REAL(IAND(irga(j),15))*6.25
      IF (isnan(ec(h2o,j)).OR.isnan(ec(co2,j)) .OR.  &
          IAND(irga(j),irgamask) /= irgamask .OR.  &
          agc > agclimit)THEN
        mask(j)=.TRUE.
      ENDIF
    ENDDO
    n=COUNT(mask)
    CALL fillnan(mask,ec(h2o,:),nbuf,bad_remove,bad_interpol,spco,ii)
    ch(h2o,:)=mask
    CALL fillnan(mask,ec(co2,:),nbuf,bad_remove,bad_interpol,spco,ii)
    ch(co2,:)=mask
    CALL fillnan(mask,ec(pres,:),nbuf,bad_remove,bad_interpol,spco,ii)
    ch(pres,:)=mask
    qm(h2o,qmnan)=REAL(ii)/REAL(nbuf)
    qm(co2,qmnan)=REAL(ii)/REAL(nbuf)
    qm(pres,qmnan)=REAL(ii)/REAL(nbuf)
    IF (n > 0) THEN
      CALL log_verbose('bad values LiCOR :'//istr(n)//' removed:'//istr(n-ii))
    ENDIF
    !     Quality checks:
    !     letter mark tests after Vickers & Mahrt
    !     numbers mark extended tests and corrections

    !     time between data points
    dt=REAL(ectime(nbuf)-ectime(1))/(1000.*REAL(nbuf))
    !     d. Absolute limits
    IF (.NOT.disable(lim)) THEN
      CALL qclimit (ec(ux,:),ec(uy,:),ec(uz,:) ,ec(ts,:),qec,ppm,mxrec,nbuf  &
          ,limu,limw,limtl,limth,limql,limqh,limcl,limch ,flag(1:6,lim))
    ELSE
      flag(:,lim)=0
    END IF
    !     a. Spikes
    IF (.NOT.disable(spk)) THEN
      wid=INT(REAL(l1)/dt)
      DO v=1,nval
        tmpec=ec(v,:)
        CALL qcspike(tmpec,mxrec,nbuf,wid,spth,spin,spco,spcr,spfill  &
            ,qm(v,qmspk),flag(v,spk))
        IF (despike == spk) THEN
          DO i=1,nbuf
            IF (ec(v,i) /= tmpec(i)) ch(v,i)=.true.
          END DO
          ec(v,:)=tmpec
        END IF
      END DO
    ELSE
      flag(:,spk)=0
      qm(:,qmspk)=nan
    END IF
    !     9. Spikes based on change rate
    IF (.NOT.disable(spk)) THEN
      mrate(1)=chr_u
      mrate(2)=chr_u
      mrate(3)=chr_w
      mrate(4)=chr_t
      mrate(5)=chrh2o
      mrate(6)=chrco2
      mrate(7)=chrpres
      DO v=1,nval
        IF (notnan(mrate(v))) THEN
          tmpec=ec(v,:)
          CALL qcratespike (tmpec,mxrec,nbuf,mrate(v),chrcr,spfill  &
              ,qm(v,qmrat),qm(v,qmcsp),flag(v,chr))
          IF (despike == chr) THEN
            DO i=1,nbuf
              IF (ec(v,i) /= tmpec(i)) ch(v,i)=.true.
            END DO
            ec(v,:)=tmpec
          END IF
        ELSE
          qm(v,qmrat)=0.
          qm(v,qmcsp)=0.
        ENDIF
      END DO
    END IF
    !     10. Spikes based on median absolute deviation
    IF (.NOT.disable(mad)) THEN
      DO v=1,nval
        tmpec=ec(v,:)
        CALL qcmadspike (tmpec,mxrec,nbuf,mader,madth,madcr,spfill  &
            ,qm(v,qmmsp),flag(v,mad))
        IF (despike == mad) THEN
          DO i=1,nbuf
            IF (ec(v,i) /= tmpec(i)) ch(v,i)=.true.
          END DO
          ec(v,:)=tmpec
        END IF
      END DO
    ELSE
      flag(:,mad)=0
    END IF
    !     b. Amplitude Resolution
    IF (.NOT.disable(res)) THEN
      wid=widampres
      DO v=1,6
        CALL qcampres(ec(v,:),mxrec,nbuf,wid,mxem ,qm(v,qmebi),flag(v,res))
      END DO
    ELSE
      flag(:,res)=0
      qm(:,qmebi)=nan
    END IF
    !     c. Dropouts
    IF (.NOT.disable(drp)) THEN
      wid=widdropout
      DO v=1,6
        CALL qcdropout(ec(v,:),mxrec,nbuf,wid,maxcon1,maxcon2  &
            ,qm(v,qmcon),flag(v,drp))
      END DO
    ELSE
      flag(:,drp)=0
      qm(:,qmcon)=nan
    END IF
    !     e. Higher Moments
    IF (.NOT.disable(mom)) THEN
      DO v=1,6
        CALL qchimom(ec(v,:),mxrec,nbuf,maxskew,minkurt,maxkurt  &
            ,qm(v,qmskw),qm(v,qmkrt),flag(v,mom))
      END DO
    ELSE
      flag(:,mom)=0
      qm(:,qmskw)=nan
      qm(:,qmkrt)=nan
    END IF
    !     13. Higher moments compared to beta distribution
    IF (.NOT.disable(bet)) THEN
      DO v=1,6
        CALL qcbeta(ec(v,:),mxrec,nbuf,bettol,(betdet /= 0)  &
            ,qm(v,qmbdv),partmp,flag(v,bet))
        qm(v,qmbpp)=partmp(1)
        qm(v,qmbpq)=partmp(2)
        qm(v,qmbpi)=partmp(3)
        qm(v,qmbpx)=partmp(4)
      END DO
    ELSE
      flag(:,bet)=0
      qm(:,qmbdv)=nan
      qm(:,qmbpp)=nan
      qm(:,qmbpq)=nan
      qm(:,qmbpi)=nan
      qm(:,qmbpx)=nan
    END IF
    !     h. Lag correlation
    IF (.NOT.disable(lag)) THEN
      wid=INT(REAL(l2)/dt)
      CALL qclagcor (ec(h2o,:),ec(uz,:),mxrec,nbuf,wid ,qm(1,qmlag),flag(1,lag))
      flag(2:nval,lag)=flag(1,lag)
      qm(2:6,qmlag)=qm(1,qmlag)
    ELSE
      flag(:,lag)=0
      qm(:,qmlag)=nan
    END IF
    !     i. covariance maximization by lag correction
    IF (.NOT.disable(cmx)) THEN
      qm(:,qmcmx)=nan
      wid=INT(REAL(l2)/(REAL(invtime(2)-invtime(1)) /(1000.*REAL(nbuf))))
      CALL dolagcor(ec(ux,:),ec(uy,:),ec(uz,:),posson,poshyg  &
          ,uyaw,xyaw,mxrec,nbuf,wid,dt,ec(h2o,:),qm(h2o,qmcmx))
      CALL dolagcor(ec(ux,:),ec(uy,:),ec(uz,:),posson,posco2  &
          ,uyaw,xyaw,mxrec,nbuf,wid,dt,ec(co2,:),qm(co2,qmcmx))
    END IF
    !     16. Fraction of surviving data
    IF (.NOT.disable(srv)) THEN
      DO v=1,6
        surv=REAL(nbuf-count(ch(v,1:nbuf)))/REAL(nbuf)
        flag(v,srv)=0
        IF (surv < msurv1) flag(v,srv)=1
        IF (surv < msurv2) flag(v,srv)=2
        qm(v,qmsrv)=surv
      END DO
    ELSE
      flag(:,vst)=0
      qm(:,qmvst)=nan
    END IF
    !     f. Discontinuities
    IF (.NOT.disable(dis)) THEN
      wid=INT(REAL(l1)/dt)
      DO v=1,6
        CALL qcdisco(ec(v,:),mxrec,nbuf,wid ,qm(v,qmtrs),qm(v,qmvrn),flag(v,dis))
      END DO
    ELSE
      flag(:,dis)=0
      qm(:,qmtrs)=nan
      qm(:,qmvrn)=nan
    END IF
    !     g. Nonsationarity
    IF (.NOT.disable(nst)) THEN
      hdi=90.
      CALL qcnonstat (ec(ux,:),ec(uy,:),hdi,mxrec,nbuf,minred,maxrn  &
          ,qm(1,qmred),qm(1,qmrnu),qm(1,qmrnv),qm(1,qmrns) ,flag(1,nst))
      flag(2:6,nst)=flag(1,nst)
      DO v=qmred,qmrns
        qm(2:6,v)=qm(1,v)
      END DO
    ELSE
      flag(:,nst)=0
      DO v=qmred,qmrns
        qm(:,v)=nan
      END DO
    END IF
    !     11. Stationarity following Foken & Wichura
    IF (.NOT.disable(fws)) THEN
      DO v=1,6
        IF (v /= 3) CALL qcfwstat (ec(uz,:),ec(v,:),mxrec,nbuf,fwsub  &
            ,fwlim1,fwlim2 ,qm(v,qmfwd),flag(v,fws))
      END DO
    ELSE
      flag(:,fws)=0
      qm(:,qmfwd)=nan
    END IF
    !     12. Stationarity from flux by linear trend
    IF (.NOT.disable(cot)) THEN
      DO v=4,6
        CALL qccotrend (ec(uz,:),ec(v,:),mxrec,nbuf,cotlimit  &
            ,qm(v,qmtrd),flag(v,cot))
      END DO
    ELSE
      flag(:,cot)=0
      qm(:,qmtrd)=nan
    END IF
    !     14. Stationarity of variance
    IF (.NOT.disable(vst)) THEN
      wid=INT(REAL(l1)/dt)
      DO v=1,6
        CALL qcvarstat (ec(v,:),mxrec,nbuf,wid,vstlim ,qm(v,qmvst),flag(v,vst))
      END DO
    ELSE
      flag(:,vst)=0
      qm(:,qmvst)=nan
    END IF
    !     15. turbulent fraction
    IF (.NOT.disable(ftu)) THEN
      wid=INT(REAL(lf)/dt)
      DO v=1,6
        IF (v /= 3) CALL qcfturb (ec(uz,:),ec(v,:),mxrec,nbuf,wid  &
            ,ftmin1,ftmin2 ,qm(v,qmftu),flag(v,ftu))
      END DO
    ELSE
      flag(:,ftu)=0
      qm(:,qmftu)=nan
    END IF

!     replace nan by special value, if wanted
    IF (.NOT.isnan(outnan)) THEN
      DO icol=1,nval
        DO j=1,nbuf
          IF (isnan(ec(icol,j))) ec(icol,j)=outnan
        END DO
      END DO
      CALL log_verbose('nan replaced by '//rstr(outnan))
    END IF

!     ---------------------------------------------------

    CALL log_info('done processing')
    WRITE (tmpstr,'(9a10)') (varnamf(ii),ii=1,7)
    CALL log_verbose(trim(tmpstr))
    WRITE (tmpstr,'(9g10.3)') (maxval(ec(ii,1:nbuf)),ii=1,7)
    CALL log_verbose(trim(tmpstr))
    WRITE (tmpstr,'(9g10.3)') (minval(ec(ii,1:nbuf)),ii=1,7)
    CALL log_verbose(trim(tmpstr))

!      write despiked data
    IF (ncout) THEN !   NetCDF output for despiked data

!$OMP CRITICAL

!     ! open existing netCDF dataset
      STATUS=nf90_open(trim(dpath)//'/'//trim(ofname(ofidx(intv)))//'.nc' &
                       ,nf90_write, ncid)
      IF (STATUS /= nf90_noerr) CALL handle_err(STATUS)
!     ! provide new variable values
      DO j=1,nbuf
        tmparr=time2arr(ectime(j))
        clock(j)=DBLE(tmparr(4))+DBLE(REAL(tmparr(5))/REAL(60))  &
            +DBLE(REAL(tmparr(6))/REAL(3600))  &
            +DBLE(REAL(tmparr(7))/REAL(3600000))
        nctime(1,j)=REAL(tmparr(1))
        nctime(2,j)=REAL(doy(tmparr(1),tmparr(2),tmparr(3)))
        nctime(3,j)=REAL(tmparr(4)*100+tmparr(5))
        nctime(4,j)=REAL(tmparr(6))+REAL(tmparr(7))/REAL(1000)
      END DO
      STATUS=nf90_put_var(ncid, clid ,clock(1:nbuf)  &
          ,start=spread(nodat,1,1) ,count=spread(nbuf,1,1))
      DO icol=1,4
        STATUS=nf90_put_var(ncid, varid(icol) ,nctime(icol,1:nbuf)  &
            ,start=spread(nodat,1,1) ,count=spread(nbuf,1,1))
        IF (STATUS /= nf90_noerr) CALL handle_err(STATUS)
      END DO
      DO icol=1,6
        STATUS=nf90_put_var(ncid, varid(icol+4) ,ec(icol,1:nbuf)  &
            ,start=spread(nodat,1,1) ,count=spread(nbuf,1,1))
        IF (STATUS /= nf90_noerr) CALL handle_err(STATUS)
      END DO
      IF (col_f(diag_csat) > 0) THEN
        STATUS=nf90_put_var(ncid, varid(11) ,FLOAT(csat(1:nbuf))  &
            ,start=spread(nodat,1,1) ,count=spread(nbuf,1,1))
        IF (STATUS /= nf90_noerr) CALL handle_err(STATUS)
      END IF
      IF (col_f(diag_irga) > 0) THEN
        STATUS=nf90_put_var(ncid, varid(12) ,FLOAT(irga(1:nbuf))  &
            ,start=spread(nodat,1,1) ,count=spread(nbuf,1,1))
        IF (STATUS /= nf90_noerr) CALL handle_err(STATUS)
      END IF
        !   ! close: save new netCDF dataset
      STATUS=nf90_close(ncid)
      IF (STATUS /= nf90_noerr) CALL handle_err(STATUS)

!$OMP END CRITICAL

      nodat=nodat+nbuf
    END IF
    IF (toaout) THEN

!$OMP CRITICAL

!     ! TOA5 output for despiked data
      CALL get_lun(toafid)
      OPEN(toafid, &
           FILE=trim(dpath)//'/'//trim(ofname(ofidx(intv)))//'.toa5', &
           STATUS='old', POSITION='append')
      DO j=1,nbuf
        outstr=','
        ptr=len_trim(outstr)+1
        WRITE (outstr(ptr:LEN(outstr)),*) irec(j)
        DO icol=1,7
          ptr=len_trim(outstr)+1
          IF (isnan(ec(icol,j))) THEN
            WRITE(outstr(ptr:LEN(outstr)),'(a)') ',"NAN"'
          ELSE
            WRITE(outstr(ptr:LEN(outstr)),'(a1,f16.6)') ',',ec(icol,j)
          END IF
        END DO
        ptr=len_trim(outstr)+1
        WRITE (outstr(ptr:LEN(outstr)),*) ',',csat(j)
        ptr=len_trim(outstr)+1
        WRITE (outstr(ptr:LEN(outstr)),*) ',',irga(j)
        ptr=1
        DO WHILE (ptr < len_trim(outstr))
          IF (outstr(ptr:ptr) == ' ') THEN
            outstr(ptr:(len_trim(outstr)))  &
                =outstr((ptr+1):len_trim(outstr))//' '
          ELSE
            ptr=ptr+1
          END IF
        END DO
        WRITE (toafid,'(''"'',A22,''"'',A)') timestr(ectime(j)),trim(outstr)
      END DO ! j=1,nbuf
      CLOSE (toafid)

!$OMP END CRITICAL

    END IF

!$OMP CRITICAL

! write slow data to interval file
    WRITE (intfid, '(2(i3.3,x,i2.2,x,i2.2,x)'//  &
        ',f10.8,x,f8.1,x,a,x,a)') doy(invarr(1,1),invarr(2,1),invarr(3,1)),  &
        invarr(4,1),invarr(5,1), doy(invarr(1,2),invarr(2,2),invarr(3,2)),  &
        invarr(4,2),invarr(5,2), s_qf(intv),s_pp(intv),  &
        trim(ofname(ofidx(intv)))//'.nc',trim(ofname(ofidx(intv)))//'.imed'
! convert all +Inf,-Inf into nan
    DO it=1,nqm
      DO iv=1,nval
        IF (qm(iv,it) == plus_inf .OR.qm(iv,it) == minus_inf) THEN
          qm(iv,it)=nan
        END IF
      END DO
    END DO
! replace nan by special value, if wanted
    IF (.NOT.isnan(outnan)) THEN
      DO i=1,nval
        DO j=1,nqm
          IF (isnan(qm(i,j))) ec(i,j)=outnan
        END DO
      END DO
    END IF
! write flags to flags file
    WRITE (FMT,'(a,i3.3,a,i3.3,a)') '(2(i3.3,x,i2.2,x,i2.2,x),'  &
        ,nval*ntst,'(x,i1),' ,nval*nqm,'(x,g11.4))'
    WRITE (flgfid,trim(FMT)) doy(invarr(1,1),invarr(2,1),invarr(3,1)),  &
        invarr(4,1),invarr(5,1), doy(invarr(1,2),invarr(2,2),invarr(3,2)),  &
        invarr(4,2),invarr(5,2), ((flag(iv,it),iv=1,nval),it=1,ntst),  &
        ((qm(iv,it),iv=1,nval),it=1,nqm)
        !   look at the clock
    CALL log_verbose('data written')

!$OMP END CRITICAL

    CALL log_verbose(timestr(invtime(2))//' done, processed data:'//istr(nbuf))
  ELSE    ! nbuf >0
    CALL log_verbose(timestr(invtime(2))//' no data')
  END IF  ! nbuf >0
  CALL flush(6)

!$OMP END ORDERED

END DO ! intv = 1,ninv
!$OMP END PARALLEL
CLOSE(flgfid)
CLOSE(intfid)
CLOSE(flgfid)
CALL log_verbose('finished finally at '//ctime(INT(time8())))
!----------------------------------------------------------------------
contains
!----------------------------------------------------------------------

!----------------------------------------------------------------------
SUBROUTINE handle_err(STATUS)
  IMPLICIT NONE
  INTEGER, intent ( in) :: STATUS
  IF(STATUS /= nf90_noerr) THEN
    CALL log_error(trim(nf90_strerror(STATUS)))
    STOP 'Stopped'
  END IF
END SUBROUTINE handle_err
!----------------------------------------------------------------------
SUBROUTINE preconfig(qccfile,path,prefix)

  ! get config values for quality checks

  IMPLICIT NONE
  CHARACTER (LEN=*) :: qccfile,path,prefix
  CHARACTER (LEN=1024) :: iline,filename
  CHARACTER (LEN=32) :: token
  INTEGER   :: iotmp,iconf,qccfid
  LOGICAL   :: FILE


  ! first set defaults

  ! slow reference consitency limits
  limrrfl=0.
  limrrfh=100.
  limrtcl=-30.
  limrtch=50.
  limrppl=750.
  limrpph=1100.
  ! instrument flags
  csatmask=b'1111000000000000' ! bits that must me lo
  irgamask=b'11110000'         ! bits that must be hi
  agclimit=70.
  ! 1 spikes
  l1=300
  spth=3.5
  spin=0.2
  spco=3
  spcr=0.01
  ! 2 amplitude resolution
  widampres=1000
  mxem=0.5
  ! 3 dropouts
  widdropout=1000
  maxcon1=0.10
  maxcon2=0.06
  ! 4 absolute limits
  limu=50.
  limw=10.
  limtl=-20.
  limth=50.
  limql=0.
  limqh=30.
  limcl=30.
  limch=1000.
  ! 5 higher moments
  maxskew(1)=1
  maxskew(2)=2
  minkurt(1)=2
  maxkurt(1)=5
  minkurt(2)=1
  maxkurt(2)=8
  ! 7 nonstationarity
  minred=0.9
  maxrn=0.5
  ! 8 lag correlation
  l2=2
  ! 9 change rate spikes
  chr_u=5.        !m/s
  chr_w=5.        !m/s
  chr_t=5.        !K
  chrh2o=3.6      !g/m^3  (0.714 kg/m^3 *  5.E-3 mol/mol)
  chrco2=20.      !mg/m^3 (1.960 kg/m^3 * 10.E-6 mol/lol)
  chrpres=60000.  !Pa/s from max 500hPa/0.300s @ Druck RPT-410 sensor
  chrcr=0.01
  ! 10 mad spikes
  mader=0
  madth=1.48*7.0
  madcr=0.01
  ! 11 stationariry after Foken & Wichura
  fwsub=6
  fwlim1=0.30
  fwlim2=0.75
  ! 12 stationarity from flux by linear trend
  cotlimit=0.30
  ! 13 Higher moments compared to beta distribution
  bettol=1.
  betdet=1.
  ! 14 Stationarity of variance
  vstlim=3.
  ! 15 Turbulent fraction
  lf=75
  ftmin1=0.70
  ftmin2=0.50
  ! 16 Surving values
  msurv1=0.99
  msurv2=0.90
  ! value representing nans in despiked output
  spfill=1     ! interpolate spikes
  outnan=-9999.

  ! then read configuartion file if present

  ! decide to read separate file or command buffer
  IF (trim(qccfile) /= '-') THEN
    FILE=.true.
  ELSE
    FILE=.false.
  END IF
  !       CALL log_info('#',qccfile,'#',path,'#',prefix,'#',file)
  ! open file if needed
  IF (FILE) THEN
    filename=trim(path)//'/'//trim(qccfile)
    CALL get_lun(qccfid)
    OPEN (qccfid,FILE=trim(filename),STATUS='old',IOSTAT=IOSTAT)
    IF (IOSTAT == 0) THEN
      CALL log_verbose('reading qc configuration from '//trim(qccfile))
    ELSE
      CALL log_error('failed to open qc configuration file: '//trim(qccfile))
      STOP
    END IF
  ELSE
    CALL log_verbose('reading qc configuration from command buffer')
  END IF
  ! loop declarations
  IOSTAT=0
  iconf=1
  DO WHILE (IOSTAT == 0)
    token=''
    value=nan
    IF (FILE) THEN
  ! get one declaration from file
      READ (qccfid,'(a)',IOSTAT=IOSTAT) iline
  !         ignore comment lines and EOF
      IF (IOSTAT == 0.AND.INDEX(iline,'#') /= 1) THEN
  !           strip appended comments
        IF (INDEX(iline,'#') > 1) THEN
          iline=iline(1:INDEX(iline,'#')-1)
        END IF
  !           strip leading blanks
        DO WHILE (iline(1:1) == ' '.AND.len_trim(iline) > 1)
          iline=iline(2:len_trim(iline))
        END DO
  !           cut remaning string at first space
        IF (len_trim(iline) > 0 .AND. INDEX(iline,' ') < len_trim(iline)) THEN
  !             CALL log_info(trim(iline))
          token=iline(1:(INDEX(iline,' ')-1))
          iotmp=0
          READ(iline((INDEX(iline,' ')+1):len_trim(iline)),*  &
              ,IOSTAT=iotmp) value
        ELSE
          iotmp=2
          token=trim(iline)
        END IF
      ELSE
        iotmp=1
        token=""
      END IF
    ELSE
  ! get one declaration from command buffer
      token=upcase(trim(conftok(iconf)))
      iline=getconf(token,nconf,conftok,confstor)
      READ(iline,*,IOSTAT=iotmp) value
      IF (INDEX(token,trim(upcase(prefix))) /= 1) THEN
        token=''
        iotmp=1
      ELSE
        token=token(len_trim(prefix)+1:)
      END IF
    END IF
    IF (iotmp /= 0) value=nan
  ! interpret declarations:
  ! ignore others
    IF (token == '') THEN
  ! slow reference consitency limits
    ELSE IF (trim(token) == upcase('limrrfl')) THEN
      limrrfl=value
    ELSE IF (trim(token) == upcase('limrrfh')) THEN
      limrrfh=value
    ELSE IF (trim(token) == upcase('limrtcl')) THEN
      limrtcl=value
    ELSE IF (trim(token) == upcase('limrtch')) THEN
      limrtch=value
    ELSE IF (trim(token) == upcase('limrppl')) THEN
      limrppl=value
    ELSE IF (trim(token) == upcase('limrpph')) THEN
      limrpph=value
  ! instrument flags
    ELSE IF (trim(token) == upcase('csatmask')) THEN
      csatmask=nint(value)
    ELSE IF (trim(token) == upcase('irgamask')) THEN
      irgamask=nint(value)
    ELSE IF (trim(token) == upcase('agclimit')) THEN
      agclimit=value
  ! 1 spikes
    ELSE IF (trim(token) == upcase('L1')) THEN
      l1=INT(value)
    ELSE IF (trim(token) == upcase('spth')) THEN
      spth=value
    ELSE IF (trim(token) == upcase('spin')) THEN
      spin=value
    ELSE IF (trim(token) == upcase('spco')) THEN
      spco=nint(value)
    ELSE IF (trim(token) == upcase('spcr')) THEN
      spcr=value
  ! 2 amplitude resolution
    ELSE IF (trim(token) == upcase('widampres')) THEN
      widampres=nint(value)
    ELSE IF (trim(token) == upcase('mxem')) THEN
      mxem=value
  ! 3 dropouts
    ELSE IF (trim(token) == upcase('widdropout')) THEN
      widdropout=nint(value)
    ELSE IF (trim(token) == upcase('maxcon1')) THEN
      maxcon1=value
    ELSE IF (trim(token) == upcase('maxcon2')) THEN
      maxcon2=value
  ! 4 absolute limits
    ELSE IF (trim(token) == upcase('limu')) THEN
      limu=value
    ELSE IF (trim(token) == upcase('limw')) THEN
      limw=value
    ELSE IF (trim(token) == upcase('limtl')) THEN
      limtl=value
    ELSE IF (trim(token) == upcase('limth')) THEN
      limth=value
    ELSE IF (trim(token) == upcase('limql')) THEN
      limql=value
    ELSE IF (trim(token) == upcase('limqh')) THEN
      limqh=value
    ELSE IF (trim(token) == upcase('limcl')) THEN
      limcl=value
    ELSE IF (trim(token) == upcase('limch')) THEN
      limch=value
  ! 5 higher moments
    ELSE IF (trim(token) == upcase('maxskew_1')) THEN
      maxskew(1)=value
    ELSE IF (trim(token) == upcase('maxskew_2')) THEN
      maxskew(2)=value
    ELSE IF (trim(token) == upcase('minkurt_1')) THEN
      minkurt(1)=value
    ELSE IF (trim(token) == upcase('maxkurt_1')) THEN
      maxkurt(1)=value
    ELSE IF (trim(token) == upcase('minkurt_2')) THEN
      minkurt(2)=value
    ELSE IF (trim(token) == upcase('maxkurt_2')) THEN
      maxkurt(2)=value
  ! 7 nonstationarity
    ELSE IF (trim(token) == upcase('minred')) THEN
      minred=value
    ELSE IF (trim(token) == upcase('maxrn')) THEN
      maxrn=value
  ! 8 lag correlation
    ELSE IF (trim(token) == upcase('L2')) THEN
      l2=INT(value)
  ! 9 change rate spikes
    ELSE IF (trim(token) == upcase('chr_u')) THEN
      chr_u=value
    ELSE IF (trim(token) == upcase('chr_w')) THEN
      chr_w=value
    ELSE IF (trim(token) == upcase('chr_t')) THEN
      chr_t=value
    ELSE IF (trim(token) == upcase('chrh2o')) THEN
      chrh2o=value
    ELSE IF (trim(token) == upcase('chrco2')) THEN
      chrco2=value
    ELSE IF (trim(token) == upcase('chrpres')) THEN
      chrpres=value
    ELSE IF (trim(token) == upcase('chrcr')) THEN
      chrcr=value
  ! 10 mad spikes
    ELSE IF (trim(token) == upcase('mader')) THEN
      mader=nint(value)
    ELSE IF (trim(token) == upcase('madth')) THEN
      madth=value
    ELSE IF (trim(token) == upcase('madcr')) THEN
      madcr=value
  ! 11 stationariry after Foken & Wichura
    ELSE IF (trim(token) == upcase('fwlim1')) THEN
      fwlim1=value
    ELSE IF (trim(token) == upcase('fwlim2')) THEN
      fwlim2=value
    ELSE IF (trim(token) == upcase('fwsub')) THEN
      fwsub=INT(value)
  ! 12 stationarity from flux by linear trend
    ELSE IF (trim(token) == upcase('cotlimit')) THEN
      cotlimit=value
  ! 13 Higher moments compared to beta distribution
    ELSE IF (trim(token) == upcase('bettol')) THEN
      bettol=value
    ELSE IF (trim(token) == upcase('betdet')) THEN
      betdet=value
  ! 14 Stationarity of variance
    ELSE IF (trim(token) == upcase('vstlim')) THEN
      vstlim=value
  ! 16 Surving values
    ELSE IF (trim(token) == upcase('Lf')) THEN
      lf=INT(value)
    ELSE IF (trim(token) == upcase('ftmin1')) THEN
      ftmin1=value
    ELSE IF (trim(token) == upcase('ftmin2')) THEN
      ftmin2=value
  ! 16 Surving values
    ELSE IF (trim(token) == upcase('msurv1')) THEN
      msurv1=value
    ELSE IF (trim(token) == upcase('msurv2')) THEN
      msurv2=value
  ! value representing nans in despiked output
    ELSE IF (trim(token) == upcase('spfill')) THEN
      spfill=INT(value)
    ELSE IF (trim(token) == upcase('outnan')) THEN
      outnan=value
    ELSE
      CALL log_warning('unkown config value: '//trim(token))
    END IF
    iconf=iconf+1
    IF (.NOT.FILE.AND.iconf > nconf) THEN
      IOSTAT=-2
    END IF
  END DO
  IF (FILE) THEN
    CLOSE(qccfid)
  END IF
  CALL log_verbose('done reading qc configuration values:'//istr(iconf-1))
END SUBROUTINE

!----------------------------------------------------------------------
SUBROUTINE fast_columns (fccfile,path,prefix)

  !     parse csi2ncdf fomat description

  IMPLICIT NONE
  CHARACTER (LEN=*) :: fccfile,path,prefix
  CHARACTER (LEN=1024) :: iline,filename
  CHARACTER (LEN=32) :: token
  CHARACTER (LEN=32) :: vn,vu
  INTEGER  :: vc,ic,iv,il,ii,iu,iotmp
  ! reset columns and open file
  col_f=-1
  ! select source: buffer or file
  IF (fccfile == '-') THEN
    CALL log_verbose('reading fast data format from command buffer')
    DO ic=1,nconf
      token=upcase(trim(conftok(ic)))
      iline=getconf(token,nconf,conftok,confstor)
  ! inore other prefixes
      IF (INDEX(token,trim(upcase(prefix))) == 1) THEN
        token=token(len_trim(prefix)+1:)
        iotmp=1
        IF      (trim(token) == upcase('U_col')) THEN
          READ(iline,*,IOSTAT=iotmp) col_f(ux)
        ELSE IF (trim(token) == upcase('V_col')) THEN
          READ(iline,*,IOSTAT=iotmp) col_f(uy)
        ELSE IF (trim(token) == upcase('W_col')) THEN
          READ(iline,*,IOSTAT=iotmp) col_f(uz)
        ELSE IF (trim(token) == upcase('CO2_col')) THEN
          READ(iline,*,IOSTAT=iotmp) col_f(co2)
        ELSE IF (trim(token) == upcase('Humidity_col')) THEN
          READ(iline,*,IOSTAT=iotmp) col_f(h2o)
        ELSE IF (trim(token) == upcase('Tsonic_col')) THEN
          READ(iline,*,IOSTAT=iotmp) col_f(ts)
        ELSE IF (trim(token) == upcase('Press_col')) THEN
          READ(iline,*,IOSTAT=iotmp) col_f(pres)
        ELSE IF (trim(token) == upcase('diag_col')) THEN
          READ(iline,*,IOSTAT=iotmp) col_f(diag_csat)
        ELSE IF (trim(token) == upcase('agc_col')) THEN
          READ(iline,*,IOSTAT=iotmp) col_f(diag_irga)
        ELSE
          CALL log_warning('unkown token '//trim(token))
        END IF
        IF (iotmp /= 0) THEN
          CALL log_error('non-numeric value assigned to '//  &
              trim(token)//': '//trim(iline))
          STOP
        END IF
      END IF
    END DO
  ! selcted source: file
  ELSE
    filename=trim(path)//'/'//trim(fccfile)
    OPEN (fccfid,FILE=filename,STATUS='old',IOSTAT=IOSTAT)
  ! if found use file else use defaults
    IF (IOSTAT == 0) THEN
      CALL log_verbose('using fast data format file '//trim(fccfile))
      DO WHILE (IOSTAT == 0)
        READ (fccfid,'(a)',IOSTAT=IOSTAT) iline
  ! ignore empty lines
        IF (iline == ''.OR.IOSTAT < 0) cycle
  ! remove double spaces
        DO WHILE (INDEX(trim(iline),'  ') > 0)
          iline(INDEX(trim(iline),'  '):len_trim(iline))  &
              =iline(INDEX(trim(iline),'  ')+1:len_trim(iline))//'<'
        END DO
  ! remove spaces next to "="
        DO WHILE (INDEX(trim(iline),'= ') > 0)
          iline(INDEX(trim(iline),'= ')+1:len_trim(iline))  &
              =iline(INDEX(trim(iline),'= ')+2:len_trim(iline))//' '
        END DO
        DO WHILE (INDEX(trim(iline),' =') > 0)
          iline(INDEX(trim(iline),' ='):len_trim(iline))  &
              =iline(INDEX(trim(iline),' =')+1:len_trim(iline))//' '
        END DO
        iline=trim(iline)//' EOL'
  !           CALL log_info(trim(iline))
  ! read data from linea
        ic=INDEX(iline,'col_num=')
        iv=INDEX(iline,'var_name=')
        iu=INDEX(iline,'units=')
        IF (MIN(ic,iv,iu) == 0) cycle
        il=len_trim(iline)
  !           CALL log_info(iline(ic+8:ic-1+index(iline(ic:il),' ')),'->')
  !      &           ,iline(iv+9:iv-1+index(iline(iv:il),' '))
        READ (iline(ic+8:ic-1+INDEX(iline(ic:il),' ')),*)     vc
        READ (iline(iv+9:iv-1+INDEX(iline(iv:il),' ')),'(a)') vn
        READ (iline(iu+6:iu-1+INDEX(iline(iu:il),' ')),'(a)') vu
  ! remove quotes
        DO WHILE (INDEX(vn,'"') > 0)
          vn(INDEX(trim(vn),'"'):len_trim(vn))  &
              =vn(INDEX(trim(vn),'"')+1:len_trim(vn))//' '
        END DO
        DO WHILE (INDEX(vu,'"') > 0)
          vu(INDEX(trim(vu),'"'):len_trim(vu))  &
              =vu(INDEX(trim(vu),'"')+1:len_trim(vu))//' '
        END DO
  ! find columns
        DO ii=1,9
          IF (trim(vn) == trim(varnamf(ii))) THEN
            col_f(ii)=vc-3  ! for compatibilty with csi2ncdf !!
          END IF
        END DO
      END DO
    ELSE
      CALL log_error('ERROR: opening fast data column file'//trim(filename))
      STOP
    END IF
  END IF
  CALL log_debug('fast column order:')
  DO ii=1,9
    CALL log_debug(istr(col_f(ii))//' -> '//trim(varnamf(ii)))
  END DO
  !       CALL log_debug(col_f)
  CLOSE(fccfid)
END SUBROUTINE


!----------------------------------------------------------------------
SUBROUTINE slow_columns (sccfile,path,prefix)

  !     parse csi2ncdf fomat description

  IMPLICIT NONE
  CHARACTER (LEN=*) :: sccfile,path,prefix
  CHARACTER (LEN=1024) :: iline,filename
  CHARACTER (LEN=32) :: vn,vu
  INTEGER  :: vc,ic,iv,il,ii,iu,iotmp
  ! reset columns
  col_s=-1
  ! select source: buffer or file
  IF (sccfile == '-') THEN
    CALL log_verbose('reading slow data format from command buffer')
    DO ic = 1,nconf
      token=upcase(trim(conftok(ic)))
      iline=getconf(token,nconf,conftok,confstor)
 ! inore other prefixes
      IF (INDEX(token,trim(upcase(prefix))) == 1) THEN
        token=token(len_trim(prefix)+1:)
        iotmp=1
        IF (trim(token) == upcase('Tref_col')) THEN
          READ(iline,*,IOSTAT=iotmp) col_s(stc)
        ELSE IF (trim(token) == upcase('RelHum_col')) THEN
          READ(iline,*,IOSTAT=iotmp) col_s(srh)
        ELSE IF (trim(token) == upcase('Pref_col')) THEN
          READ(iline,*,IOSTAT=iotmp) col_s(spp)
        ELSE
          CALL log_warning('unkown token '//trim(conftok(ic)))
        END IF
        IF (iotmp /= 0) THEN
          CALL log_error('in numeric value assigned to '//  &
              trim(token)//': '//trim(iline))
          STOP
        END IF
      END IF
    END DO
  ! selcted source: file
  ELSE
    filename=trim(path)//'/'//trim(sccfile)
    OPEN (sccfid,FILE=trim(filename),STATUS='old',IOSTAT=iotmp)
  ! if found use file else use defaults
    IF (iotmp == 0) THEN
      CALL log_verbose('using slow data conf file '//trim(sccfile))
      DO WHILE (IOSTAT == 0)
        READ (sccfid,'(a)',IOSTAT=IOSTAT) iline
  ! remove double spaces
        DO WHILE (INDEX(trim(iline),'  ') > 0)
          iline(INDEX(trim(iline),'  '):len_trim(iline))  &
              =iline(INDEX(trim(iline),'  ')+1:len_trim(iline))//'<'
        END DO
  ! remove spaces next to "="
        DO WHILE (INDEX(trim(iline),'= ') > 0)
          iline(INDEX(trim(iline),'= ')+1:len_trim(iline))  &
              =iline(INDEX(trim(iline),'= ')+2:len_trim(iline))//' '
        END DO
        DO WHILE (INDEX(trim(iline),' =') > 0)
          iline(INDEX(trim(iline),' ='):len_trim(iline))  &
              =iline(INDEX(trim(iline),' =')+1:len_trim(iline))//' '
        END DO
        iline=trim(iline)//' EOL'
  !           CALL log_debug(trim(iline))
  ! read data from linea
        ic=INDEX(iline,'col_num=')
        iv=INDEX(iline,'var_name=')
        iu=INDEX(iline,'units=')
        IF (MIN(ic,iv,iu) == 0) cycle
        il=len_trim(iline)
        READ (iline(ic+8:ic-1+INDEX(iline(ic:il),' ')),*)     vc
        READ (iline(iv+9:iv-1+INDEX(iline(iv:il),' ')),'(a)') vn
        READ (iline(iu+6:iu-1+INDEX(iline(iu:il),' ')),'(a)') vu
  ! remove quotes
        DO WHILE (INDEX(vn,'"') > 0)
          vn(INDEX(trim(vn),'"'):len_trim(vn))  &
              =vn(INDEX(trim(vn),'"')+1:len_trim(vn))//' '
        END DO
        DO WHILE (INDEX(vu,'"') > 0)
          vu(INDEX(trim(vu),'"'):len_trim(vu))  &
              =vu(INDEX(trim(vu),'"')+1:len_trim(vu))//' '
        END DO
  ! find columns
        DO ii=1,3
          IF (trim(vn) == trim(varnams(ii))) THEN
            col_s(ii)=vc-3  ! for compatibilty with csi2ncdf !!
            CALL log_debug(istr(col_s(ii))//' -> '//trim(varnams(ii)))
          END IF
        END DO
      END DO
    ELSE
      CALL log_error('ERROR: opening slow data column file'//trim(filename))
      STOP
    END IF
  END IF
  CALL log_debug('slow column order:')
  DO ii=1,3
    CALL log_debug(istr(col_s(ii))//' -> '//trim(varnams(ii)))
  END DO
  !       CALL log_debug(col_s)
  CLOSE(sccfid)
END SUBROUTINE

!----------------------------------------------------------------------
SUBROUTINE fillnan(mask,values,nbuf,remove,interpol,maxgap,stillbad)
!----------------------------------------------------------------------
! remove bad values from VALUES, MASK indicates bad values as .TRUE.
! remove = .TRUE. : bad values are set to nan
! interpol = .TRUE. : bad values are interpolated
! maxgap = max number of consecutive values that are interpolated
!
! returns reparied VALUES, MASK indicates changed values as .TRUE.
! stillbad = number of bad values remaining in returned values
!----------------------------------------------------------------------
  IMPLICIT NONE
  LOGICAL,INTENT(INOUT) :: mask(:)
  REAL,INTENT(INOUT)    :: values(:)
  LOGICAL,INTENT(IN)    :: remove,interpol
  INTEGER,INTENT(IN)    :: nbuf,maxgap
  INTEGER,INTENT(OUT)   :: stillbad
  INTEGER               :: j,ii,jj,nbad,nrm
  REAL                  :: linrat
  LOGICAL,ALLOCATABLE   :: isbad(:),changed(:)
  ii=0;nbad=0;nrm=0
  ALLOCATE(isbad(size(mask)))
  ALLOCATE(changed(size(mask)))
  changed=.FALSE.
  isbad=mask
  DO j=1,nbuf
  !       if one component or ts is nan or csat is flagged
    IF (isbad(j))THEN
  !         count gap lengt
      ii=ii+1
      nbad=nbad+1
      IF (remove.AND.notnan(values(j))) THEN
        changed(j)=.true.
        values(j)=nan
      END IF
  !       if gap ends ( ii>0 => valid data follows a data gap )
    ELSE IF (ii > 0) THEN
  !         if gap is not too long: interpolate
      IF (ii <= maxgap.AND.interpol) THEN
  !           interpolate gaps inside data
        IF (ii < j-1) THEN
          DO jj=j-ii,j-1
            linrat=REAL(jj-(j-ii-1))/REAL(ii+1)
            values(jj)=values(j-ii-1)+(values(j)-values(j-ii-1))*linrat
            changed(jj)=.true.
            isbad(jj)=.false.
          END DO
  !           interpolate gap at the beginning
        ELSE
          DO jj=1,j-1
            values(jj)=values(j)
            changed(jj)=.true.
            isbad(jj)=.false.
          END DO
        END IF
        nrm=nrm+ii
      END IF
      ii=0
    END IF
  END DO
  !     interpolate gap at the end
  IF (ii > 0 .AND. ii <= maxgap .AND. ii < nbuf .AND. interpol) THEN
    DO jj=nbuf-ii+1,nbuf
      values(jj)=values(nbuf-ii)
      changed(jj)=.true.
      isbad(jj)=.false.
    END DO
    nrm=nrm+ii
  END IF
  !     count nan values
  ii=0
  DO j=1,nbuf
    IF (isbad(j)) ii=ii+1
  END DO
  stillbad=ii
  mask=changed
END SUBROUTINE fillnan
!----------------------------------------------------------------------
SUBROUTINE usage ()
  WRITE (0,*) 'usage: ec_pre [-h] '// &
      '[-v LEVEL ] '//  &
      '[-b TIME ] '//  &
      '[-e TIME ] '// &
      '[-a SECS ] '//  &
      '[-o PATH ] '// &
      '[-s FILE(s)]'//  &
      '[-f FILE(s)]'// &
      ' - CONFIG'
  WRITE (0,*) ''
  WRITE (0,*) 'options:'
  WRITE (0,*) '         -h        : show this help'
  WRITE (0,*) '         -v LEVEL  : verbosity level [1]'
  WRITE (0,*) '         -b TIME   : begin processing timestamp'
  WRITE (0,*) '         -e TIME   : end processing timestamp'
  WRITE (0,*) '         -a SECS   : averaging interval'
  WRITE (0,*) '         -o PATH   : output directory'
  WRITE (0,*) '         -s FILE(s):  one or more slow-data input files'
  WRITE (0,*) '         -f FILE(s):  one or more slow-data input files'
  WRITE (0,*) '         CONFIG    :ec-pack main config file'
  WRITE (0,*) 'note:'
  WRITE (0,*) '         * command line arguments override settings'// &
               ' in ec-pack main config file'
  WRITE (0,*) '         * timestamp format:'// &
               ' [yyyy[/mm[/dd[-hh[:mm[:ss.ss]]]]]'
  STOP
END SUBROUTINE
!----------------------------------------------------------------------
END PROGRAM
