!----------------------------------------------------------------------

! Code converted using TO_F90 by Alan Miller
! Date: 2016-03-22  Time: 17:17:51

!----------------------------------------------------------------------
module ec_common
!----------------------------------------------------------------------

  USE ec_default

  CHARACTER (LEN=*), PARAMETER :: version='0.3.9_pre'

  ! unit numbers
  !INTEGER, PARAMETER :: cfgfid=5
  INTEGER, PARAMETER :: insfid=20
  !INTEGER, PARAMETER :: inffid=21
  !INTEGER, PARAMETER :: intfid=22
  !INTEGER, PARAMETER :: flgfid=23
  INTEGER, PARAMETER :: flxfid=24
  INTEGER, PARAMETER :: incfid=25
  INTEGER, PARAMETER :: calfid=26
  INTEGER, PARAMETER :: sccfid=27
  INTEGER, PARAMETER :: fccfid=28
  !INTEGER, PARAMETER :: qccfid=29
  !INTEGER, PARAMETER :: toafid=30
  INTEGER, PARAMETER :: polfid=31
  INTEGER, PARAMETER :: ff2fid=32
  INTEGER, PARAMETER :: outfid=33
  INTEGER, PARAMETER :: tstfid=34

  ! configuration buffer
  INTEGER, PARAMETER         :: mconf=512
  CHARACTER (LEN=8),PARAMETER:: sonprefix= 'soncal. '
  CHARACTER (LEN=8),PARAMETER:: coupprefix='coupcal.'
  CHARACTER (LEN=8),PARAMETER:: hygprefix= 'hygcal. '
  CHARACTER (LEN=8),PARAMETER:: co2prefix= 'co2cal. '
  CHARACTER (LEN=8),PARAMETER:: parprefix= 'par.    '
  CHARACTER (LEN=8),PARAMETER:: qc_prefix= 'qcconf. '
  CHARACTER (LEN=8),PARAMETER:: sccprefix= 'slowfmt.'
  CHARACTER (LEN=8),PARAMETER:: fccprefix= 'fastfmt.'
  CHARACTER (LEN=255)        :: conftok(mconf),confval(mconf)
  INTEGER :: nconf
  ! slow values definitions
  INTEGER, PARAMETER :: spp=1,srh=2,stc=3
  ! turbulence values definitions
  INTEGER, PARAMETER :: nval=7,nec=9
  INTEGER, PARAMETER :: ux=1,uy=2,uz=3,co2=4,h2o=5,ts=6,pres=7,  &
      diag_csat=8,diag_irga=9
  CHARACTER (LEN=3),PARAMETER::  &
      val(nval)=(/'ux_','uy_','uz_','co2','h2o','ts_','prs'/)


  ! prepropresscor tests definitions
  INTEGER, PARAMETER::  &
      spk=1 ,res=2 ,drp=3 ,lim=4 ,mom=5 ,dis=6 ,nst=7 ,lag=8  &
      ,chr=9 ,mad=10,fws=11,cot=12,bet=13,vst=14,ftu=15,srv=16 ,cmx=17
  INTEGER, PARAMETER :: ntst=17
  CHARACTER (LEN=3),PARAMETER::  &
      tst(ntst)=(/'spk','res','drp','lim','mom','dis','nst','lag'  &
      ,'chr','mad','fws','cot','bet','vst','ftu','srv' ,'cmx'/)
  ! quality measures definitions
  INTEGER, PARAMETER :: nqm=27
  INTEGER, PARAMETER:: qmnan=1,qmspk=2,qmebi=3,qmcon=4,qmskw=5,qmkrt=6  &
      ,qmtrs=7,qmvrn=8,qmred=9,qmrnu=10,qmrnv=11  &
      ,qmrns=12,qmlag=13,qmcsp=14,qmrat=15,qmmsp=16,qmfwd=17  &
      ,qmtrd=18,qmbdv=19,qmbpp=20,qmbpq=21,qmbpi=22,qmbpx=23  &
      ,qmvst=24,qmftu=25,qmsrv=26,qmcmx=27
  CHARACTER (LEN=5),PARAMETER::  &
      qmn(nqm)=(/'qmnan','qmspk','qmebi','qmcon','qmskw','qmkrt'  &
      ,'qmtrs','qmvrn','qmred','qmrnu','qmrnv'  &
      ,'qmrns','qmlag','qmcsp','qmrat','qmmsp','qmfwd'  &
      ,'qmtrd','qmbdv','qmbpp','qmbpq','qmbpi','qmbpx'  &
      ,'qmvst','qmftu','qmsrv','qmcmx'/)


  ! postprocessor tests definitions
  INTEGER, PARAMETER :: flt=1, flh=2 ,fle=3 ,flc=4
  INTEGER, PARAMETER :: nflx=4
  CHARACTER (LEN=3),PARAMETER:: flx(nflx)=(/'tau','h_0','e_0','fc2'/)
  INTEGER, PARAMETER:: mnw=1 ,itc=2 ,exs=3 ,fkm=4 ,exe=5
  INTEGER, PARAMETER :: npts=5
  CHARACTER (LEN=3),PARAMETER::  &
      pts(npts)=(/'mnw','itc','exs','fkm','exe'/)
  ! quality measures definitions
  INTEGER, PARAMETER :: nq2=7
  INTEGER, PARAMETER:: qmmnw=1,qmitu=2,qmitw=3,qmitq=4,qmitt=5  &
      ,qmfkf=6,qmfkx=7
  CHARACTER (LEN=5),PARAMETER::  &
      q2n(nq2)=(/'qmmnw','qmitu','qmitw','qmitq','qmitt' ,'qmfkf','qmfkx'/)

  ! logging levels
  INTEGER             :: verb=4
  INTEGER, PARAMETER:: critical=1,error=2,warning=3,info=4,&
                       verbose=5,debug=6,insane=7


  !----------------------------------------------------------------------
  !  Constants

  ! physical constants
  REAL, PARAMETER :: cp = 1004.  &
      ,g = 9.81 ,kappa = 0.4  &
      ,l_v = 2.50E6 ,pnull= 100000.  &
      ,r_l = 287. ,omega=7.2921E-5   &   ! earth rotation frequence
      ,pi=3.141592654 ,deg2rad=pi/180.

  !  EOT (end-of-text)
  CHARACTER (LEN=1), PARAMETER :: eot=char(3)


  INTERFACE str
  !----------------------------------------------------------------------
  !  converts expr into a string
  !----------------------------------------------------------------------
    MODULE PROCEDURE istr,i8str,rstr,lstr
  END INTERFACE

!----------------------------------------------------------------------
  CONTAINS
!----------------------------------------------------------------------

  !----------------------------------------------------------------------
  !   actual routines called via interface "str"
  !----------------------------------------------------------------------
  FUNCTION istr(expr) RESULT(text)
    IMPLICIT NONE
    CHARACTER (:),ALLOCATABLE :: text
    INTEGER, INTENT(IN) :: expr
    CHARACTER(LEN=32) :: chars
    WRITE (chars,*) expr
    chars=adjustl(chars)
    ALLOCATE(CHARACTER(len_trim(chars))::text)
    text=trim(chars)
  END FUNCTION istr
  FUNCTION i8str(expr) RESULT(text)
    IMPLICIT NONE
    CHARACTER (:),ALLOCATABLE :: text
    INTEGER*8, INTENT(IN) :: expr
    CHARACTER(LEN=32) :: chars
    WRITE (chars,*) expr
    chars=adjustl(chars)
    ALLOCATE(CHARACTER(len_trim(chars))::text)
    text=trim(chars)
  END FUNCTION i8str
  FUNCTION rstr(expr)  RESULT(text)
    IMPLICIT NONE
    CHARACTER (:),ALLOCATABLE :: text
    REAL, INTENT(IN) :: expr
    CHARACTER(LEN=32) :: chars
    WRITE (chars,*) expr
    chars=adjustl(chars)
    ALLOCATE(CHARACTER(len_trim(chars))::text)
    text=trim(chars)
  END FUNCTION rstr
  FUNCTION lstr(expr)
    IMPLICIT NONE
    LOGICAL, INTENT(IN) :: expr
    CHARACTER(LEN=1) :: chars,lstr
    IF (expr) THEN
      chars='T'
    ELSE
      chars='F'
    END IF
    lstr=chars
  END FUNCTION lstr
  !----------------------------------------------------------------------


  SUBROUTINE get_lun(lun)
  !----------------------------------------------------------------------
  !  returns a free FORTRAN unit number.
  !----------------------------------------------------------------------
    IMPLICIT NONE

    INTEGER :: i,io,lun
    LOGICAL :: isopen

    lun = 0
    DO i = 10, 99
      INQUIRE(UNIT=i, OPENED=isopen, IOSTAT=io)
      IF (io == 0) THEN
        IF (.NOT. isopen) THEN
          lun=i
          EXIT
        END IF
      END IF
    END DO
  END SUBROUTINE get_lun
  !----------------------------------------------------------------------

  !----------------------------------------------------------------------
  INTEGER FUNCTION getnf(line,fs)
  !----------------------------------------------------------------------
  !  get the number of fields in line, using fs as field separator
  !----------------------------------------------------------------------
  IMPLICIT NONE
  CHARACTER (LEN=*),           INTENT(IN) :: line
  CHARACTER (LEN=1), OPTIONAL, INTENT(IN) :: fs
  CHARACTER(:),ALLOCATABLE      :: tmpstr
  CHARACTER (LEN=1)             :: sep
  INTEGER                       :: ll,k,l,nf

  IF(present(fs))THEN
    sep=fs
  ELSE
    sep=','
  END IF

  nf=0
  ll=len_trim(line)
  IF (ll /= 0) THEN
    ALLOCATE(CHARACTER(ll)::tmpstr)
    tmpstr=trim(line)
    l=0
    DO WHILE (INDEX(tmpstr(l+1:),sep) > 0)
      nf=nf+1
      k=INDEX(tmpstr(l+1:),sep)
      l=l+k
  !    print *,nf,k,tmpstr(l+1:)
    END DO
    nf=nf+1
  END IF
  getnf=nf
  END FUNCTION getnf

  !----------------------------------------------------------------------
  FUNCTION field(fnr,line,fs,tst) result(str)
  !----------------------------------------------------------------------
  !  get field number fnr from line, using fs as field separators
  !  (tst=.true.): quitely ignore reading past line end in test mode
  !----------------------------------------------------------------------
  IMPLICIT NONE
  CHARACTER (:),allocatable             :: str
  CHARACTER (LEN=*),INTENT(IN)          :: line
  INTEGER, INTENT(IN)                   :: fnr
  CHARACTER (LEN=1),INTENT(IN),OPTIONAL :: fs
  LOGICAL,INTENT(IN),OPTIONAL           :: tst
  CHARACTER (LEN=1) :: sep
  INTEGER  :: l,il,ir,pos1,pos2,n
  LOGICAL  :: test

  pos1 = 1
  n = 0
  str=eot
  IF(present(fs))THEN
    sep=fs
  ELSE
    sep=','
  END IF
  IF(present(tst))THEN
    test=tst
  ELSE
    test=.false.
  END IF
  l=len_trim(line)
  DO WHILE (pos1 <= l)
    pos2 = INDEX(line(pos1:),sep)
    n = n+1
    IF (pos2 == 0) THEN
      il=pos1
      ir=l
    ELSE
      il=pos1
      ir=pos1+pos2-2
    END IF
    IF (n == fnr) str=line(il:ir)
    pos1 = ir+2
  END DO
  IF (fnr.gt.n .and. .not. test) THEN
    CALL log_warning('[field] line has not enough fields')
  ENDIF
  END FUNCTION field
  !----------------------------------------------------------------------


  CHARACTER(LEN=512) FUNCTION FILE(full)
  !----------------------------------------------------------------------
  ! pretty-print filenames without path

  CHARACTER (LEN=512) full
  IF (INDEX(full,'/') == 0) THEN
    FILE=trim(full)
  ELSE
    FILE=full((INDEX(full,'/',.true.)+1):len_trim(full))
  END IF

  END FUNCTION FILE
  !----------------------------------------------------------------------
  FUNCTION unquote(full)

  ! remove quotes enclosing a string

  CHARACTER (LEN=*) :: full
  CHARACTER (LEN=LEN(full)) unquote,out
  CHARACTER (LEN=1) qu
  INTEGER :: i1,i2
  IF (INDEX(full,"'") == 0.AND.INDEX(full,'"') == 0) THEN
    out=trim(full)
  ELSE
    IF (INDEX(full,"'") > 0) THEN
      qu="'"
    ELSE
      qu='"'
    END IF
    i1=INDEX(full,qu)+1
    IF (INDEX(full(1:len_trim(full)),qu) > 0) THEN
      i2=INDEX(full,qu,.true.)-1
      out=full(i1:i2)
    ELSE
      out=trim(full)
    END IF
  END IF
  unquote=out
  END FUNCTION unquote

  !----------------------------------------------------------------------
  FUNCTION upcase(str)

  ! convert string to uppercase

  CHARACTER (LEN=*) :: str
  CHARACTER (LEN=LEN(str)):: upcase
  INTEGER :: i,a
  upcase=str
  DO i=1,LEN(str)
    a=iachar(str(i:i))
    IF (a >= 97.AND.a < 123) upcase(i:i) = achar(a-32)
  END DO
  END FUNCTION upcase

  !----------------------------------------------------------------------
  SUBROUTINE conf2buf(confunit) ! => nconf,conftok,confval
  !----------------------------------------------------------------------
  !     routine to read configutaion into buffer array
  !     in : confunit (file unit)              : int
  ! c     out: nconf (# configration statements) : int
  ! c          conftok (configuration tokens)    : char*(*)
  ! c          confval (config value strings)    : char*(*)
  !----------------------------------------------------------------------
  IMPLICIT NONE

  INTEGER :: confunit

  INTEGER :: minc,iinc
  PARAMETER       (minc=2)
  INTEGER :: i,kindex,IOSTAT
  INTEGER :: incunit(minc)
  CHARACTER (LEN=1024) :: line
  CHARACTER (LEN=512) :: tokline, valline, dumstring
  CHARACTER (LEN=255) :: parmdir
  CHARACTER (LEN=255) :: incfile(minc)
  CHARACTER (LEN=1) :: cmtchar
  DATA            cmtchar /'#'/

  !     clear arrays
  DO i = 1,mconf
    conftok(i)=''
    confval(i)=''
  END DO
  nconf=0
  DO i = 1,minc
    incunit(i)=0
    incfile(i)=''
  END DO
  iinc=1
  incunit(1)=confunit
  incfile(1)='-'

  CALL log_verbose('current configuration:')
  IF (verb >= verbose) WRITE(*,*) cmtchar,'------8<-----------------------------'

  !     read the data
  DO WHILE (iinc > 0)
  !      after reading the main config process included files
    IF (iinc > 1) THEN
      IOSTAT=0
      dumstring=''
      IF (len_trim(parmdir) > 0) THEN
        dumstring = trim(parmdir)//'/'//trim(incfile(iinc))
      END IF
      OPEN(incunit(iinc),FILE=dumstring, STATUS='old', IOSTAT=IOSTAT)
      IF (IOSTAT /= 0) THEN
        CALL log_critical('include file not found: '//trim(dumstring))
      ELSE
        IF (verb >= verbose) THEN
          WRITE(*,*) cmtchar, ' including file ',trim(dumstring)
        ENDIF
      END IF
    END IF

  !      process the input
    IOSTAT=0
    DO WHILE (IOSTAT == 0)
      READ (incunit(iinc),'(a)',IOSTAT=IOSTAT) line
      IF (IOSTAT == 0) THEN

  !         strip old-style pre/postprocessor prefix
        kindex=INDEX(line,'//$')
        IF (kindex > 1) THEN
          line(kindex:len_trim(line)-3) =line(kindex+3:len_trim(line))//'   '
        ELSE IF (kindex == 1) THEN
          line=line(4:len_trim(line))//'   '
        END IF

  !         strip comments
        kindex=INDEX(line,cmtchar)
        IF (kindex > 1) THEN
          line=line(:kindex-1)
        ELSE IF (kindex == 1) THEN
          line=''
        END IF
  !         strip old-sytle main-config comments
        kindex=INDEX(line,'//')
        IF (kindex > 1) THEN
          line=line(:kindex-1)
        ELSE IF (kindex == 1) THEN
          line=''
        END IF

  !         only process non-empty lines
        IF (len_trim(line) > 0) THEN
  !         find the equality sign
  !             print *,'>',trim(line),'<'
          kindex = INDEX(line, '=')
  !             print *,'>=<',kindex
          IF (kindex == 0) THEN
            CALL log_warning('no equality sign found in: '//trim(line))
            CALL log_warning('assuming an empty line')
          ELSE
  !              split into token and value
  !             print *,'>',line(:kindex-1),'||',line(kindex+1:),'<'
            tokline=trim(line(:kindex-1))
            tokline=unquote(tokline)
            valline=trim(line(kindex+1:))
            valline=unquote(valline)
  !             print *,'>',trim(tokline),'||',trim(valline),'<'
  !              put into buffer
            nconf=nconf+1
            conftok(nconf)=trim(tokline)
            confval(nconf)=trim(valline)
  !              remember includes and where the are stored
            tokline=upcase(tokline)
            IF (trim(tokline) == upcase('parmdir')) THEN
              parmdir = trim(valline)
              IF (verb >= verbose) THEN
                WRITE (*,*) trim(conftok(nconf)),' == ' ,trim(confval(nconf))
              ENDIF
            ELSE IF(trim(tokline) == upcase('include')) THEN
              IF (iinc >= 2) THEN
                CALL log_critical ('ERROR: includes are not allowed '//  &
                    'in included files: '//trim(incfile(iinc)) )
              ELSE
                iinc=iinc+1
                incfile(iinc) = trim(valline)
                incunit(iinc) = incfid
  !                    write (*,*) 'info: including :',trim(incfile(iinc))
                EXIT
              END IF
            ELSE
              IF (verb >= verbose) THEN
                WRITE (*,*) trim(conftok(nconf)),' = ' ,trim(confval(nconf))
              END IF
            END IF
          END IF
        END IF
      ELSE
        CLOSE(incunit(iinc))
        IF (verb >= verbose) THEN
          WRITE (*,*) cmtchar, ' end of include ',trim(incfile(iinc))
        END IF
        iinc=iinc-1
      END IF
    END DO
  END DO

  IF (verb >= verbose) THEN
    WRITE(*,*) cmtchar,'------8<-----------------------------'
  END IF

  END SUBROUTINE conf2buf

!  !----------------------------------------------------------------------
!  SUBROUTINE buf2conf(confunit) ! => nconf,conftok,confval
!  !----------------------------------------------------------------------
!  !     routine to read configutaion into buffer array
!  !     in : confunit (file unit)              : int
!  ! c     out: nconf (# configration statements) : int
!  ! c          conftok (configuration tokens)    : char*(*)
!  ! c          confval (config value strings)    : char*(*)
!  !----------------------------------------------------------------------

!  END SUBROUTINE buf2conf(confunit)

  !----------------------------------------------------------------------
  SUBROUTINE getcalconfig(calfile,path,prefix,calpar,calval)
  use ec_nan
  IMPLICIT NONE
  CHARACTER (LEN=*),intent(in) :: calfile,path
  CHARACTER (LEN=*),intent(in):: prefix
  CHARACTER (LEN=*),intent(in):: calpar
  REAL, intent(out)           :: calval
  CHARACTER (LEN=1024)        :: iline,inam,filename
  CHARACTER (LEN=512)         :: string
  CHARACTER (LEN=32)          :: token,pattern
  INTEGER :: iconf,IOSTAT,iotmp
  REAL :: value
  calval=nan
  ! read from command buffer (if filename empty) or file
  IF (calfile /= '-') THEN
    filename=trim(path)//'/'//trim(calfile)
    OPEN (calfid,FILE=trim(filename),STATUS='old',IOSTAT=IOSTAT)
  ! if found use file else use defaults
    IF (IOSTAT == 0) THEN
      CALL log_debug('using calibration file '//trim(calfile))
      DO WHILE (IOSTAT == 0)
        READ (calfid,'(a)',IOSTAT=IOSTAT) iline
  ! ignore comment lines and EOF
        IF (IOSTAT == 0.AND.INDEX(iline,'!') /= 1) THEN
  ! strip appended comments
          IF (INDEX(iline,'!') > 1) iline=iline(1:INDEX(iline,'!')-1)
          DO WHILE (iline(1:1) == ' '.AND.len_trim(iline) > 1)
            iline=iline(2:len_trim(iline))
          END DO
          IF (len_trim(iline) > 0  &
                .AND. INDEX(iline,' ') < len_trim(iline)) THEN
            inam=iline((INDEX(trim(iline),' ',.true.)+1) :len_trim(iline))
            READ (iline(1:(INDEX(iline,' ')-1)),*) value
  !               print *,index(trim(iline),' ',.true.)+1,len_trim(iline)
  !      &               ,trim(inam),value
            IF (trim(inam) == trim(calpar)) THEN
              calval=value
            END IF
          END IF
        END IF
      END DO
    END IF
    CLOSE(calfid)
  ! read from command buffer
  ELSE
    DO iconf=1,nconf
      token=upcase(conftok(iconf))
      pattern=upcase(trim(prefix)//trim(calpar))
      string=trim(confval(iconf))
      IF (trim(token) == trim(pattern)) THEN
        READ (string,*,IOSTAT=iotmp) value
        IF (iotmp == 0) THEN
          calval=value
        ELSE
          CALL log_error('failed to convert '//  &
              'calibration value "'//trim(token)// &
              '" :"'//trim(string)//'"')
        END IF
      END IF
    END DO
  END IF
  IF (isnan(calval)) THEN
    CALL log_warning('calibration value "'//trim(calpar)//  &
        '" not found in '//trim(calfile) )
  END IF
  END SUBROUTINE getcalconfig

  !----------------------------------------------------------------------

  LOGICAL FUNCTION direxist(path,halt)
  CHARACTER (LEN=*),intent(in) :: path
  LOGICAL, intent(in),optional :: halt
  INTEGER :: IOSTAT
  LOGICAL :: result,really

  !     default for optional parameter
  really=.false.
  IF (present(halt)) THEN
    really=halt
  END IF

  OPEN (tstfid,FILE=trim(path)//'/.dir.tmp',IOSTAT=IOSTAT)
  IF (IOSTAT /= 0) THEN
    IF (really) THEN
      CALL log_critical('directory missing or not writable' //':'//trim(path))
    END IF
    result=.false.
  ELSE
    result=.true.
  END IF
  CLOSE (tstfid,STATUS='delete')
  direxist=result
  END FUNCTION direxist

  !----------------------------------------------------------------------

  SUBROUTINE logging(text,code)

  !----------------------------------------------------------------------

  !     takes the name of the calling routine (who), notification (text)
  !     and exit code (code, default=0)
  !     terminates the program showing the error message
  !     unless code is 0, then a user info is issued to stdout

  !----------------------------------------------------------------------
    IMPLICIT NONE
    CHARACTER(LEN=*),INTENT(IN):: text
    INTEGER,INTENT(IN),OPTIONAL:: code
    INTEGER :: retval
    IF (PRESENT(code)) then
       retval=code
    ELSE
       retval=info
    ENDIF
    IF (retval.EQ.critical) THEN
      WRITE (0,*) 'CRITICAL: '//text
      WRITE (0,*) text
    ELSE IF (retval.EQ.error.AND.verb.GE.error) THEN
      WRITE (0,*) 'ERROR: '//text
    ELSE IF (retval.EQ.warning.AND.verb.GE.warning) THEN
      WRITE (0,*) 'Warning: '//text
    ELSE IF (retval.EQ.info.AND.verb.GE.info) THEN
      WRITE (0,*) 'Info: '//text
    ELSE IF (retval.EQ.verbose.AND.verb.GE.verbose) THEN
      WRITE (0,*) 'Info: '//text
    ELSE IF (retval.EQ.debug.AND.verb.GE.debug) THEN
      WRITE (0,*) 'debug: '//text
    ELSE IF (retval.EQ.insane.AND.verb.GE.insane) THEN
      WRITE (0,*) text
    ENDIF
  END SUBROUTINE
  !----------------------------------------------------------------------
  ! aliases:
  SUBROUTINE log_critical(text)
    IMPLICIT NONE
    CHARACTER(LEN=*),INTENT(IN):: text
    CALL logging(trim(adjustl(text)),critical)
  END SUBROUTINE
  SUBROUTINE log_error(text)
    IMPLICIT NONE
    CHARACTER(LEN=*),INTENT(IN):: text
    CALL logging(trim(adjustl(text)),error)
  END SUBROUTINE
  SUBROUTINE log_warning(text)
    IMPLICIT NONE
    CHARACTER(LEN=*),INTENT(IN):: text
    CALL logging(trim(adjustl(text)),warning)
  END SUBROUTINE
  SUBROUTINE log_info(text)
    IMPLICIT NONE
    CHARACTER(LEN=*),INTENT(IN):: text
    CALL logging(trim(adjustl(text)),info)
  END SUBROUTINE
  SUBROUTINE log_verbose(text)
    IMPLICIT NONE
    CHARACTER(LEN=*),INTENT(IN):: text
    CALL logging(trim(adjustl(text)),verbose)
  END SUBROUTINE
  SUBROUTINE log_debug(text)
    IMPLICIT NONE
    CHARACTER(LEN=*),INTENT(IN):: text
    CALL logging(trim(adjustl(text)),debug)
  END SUBROUTINE
  SUBROUTINE log_insane(text)
    IMPLICIT NONE
    CHARACTER(LEN=*),INTENT(IN):: text
    CALL logging(trim(adjustl(text)),insane)
  END SUBROUTINE
  !----------------------------------------------------------------------
END module ec_common
