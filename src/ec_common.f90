!----------------------------------------------------------------------

! Code converted using TO_F90 by Alan Miller
! Date: 2016-03-22  Time: 17:17:51

!----------------------------------------------------------------------
module ec_common
!----------------------------------------------------------------------
  USE ec_default
  USE ISO_FORTRAN_ENV,ONLY : IOSTAT_EOR,IOSTAT_END
  IMPLICIT NONE

  CHARACTER (LEN=*), PARAMETER :: version='0.3.10_wrapper'


  ! unit numbers
  !INTEGER, PARAMETER :: cfgfid=5
  INTEGER, PARAMETER :: insfid=20
  !INTEGER, PARAMETER :: inffid=21
  !INTEGER, PARAMETER :: intfid=22
  !INTEGER, PARAMETER :: flgfid=23
  INTEGER, PARAMETER :: flxfid=24
  !INTEGER, PARAMETER :: incfid=25
  INTEGER, PARAMETER :: calfid=26
  INTEGER, PARAMETER :: sccfid=27
  INTEGER, PARAMETER :: fccfid=28
  !INTEGER, PARAMETER :: qccfid=29
  !INTEGER, PARAMETER :: toafid=30
  INTEGER, PARAMETER :: polfid=31
  INTEGER, PARAMETER :: ff2fid=32
  INTEGER, PARAMETER :: outfid=33
  INTEGER, PARAMETER :: tstfid=34


  ! special characters
  CHARACTER (LEN=1), PARAMETER :: cmtchar='#'
  CHARACTER (LEN=1), PARAMETER :: contchar='\'
  CHARACTER (LEN=1), PARAMETER :: storchar='%'

  ! configuration buffer
  INTEGER, PARAMETER         :: lentok=32
  INTEGER, PARAMETER         :: lenval=8192
  INTEGER, PARAMETER         :: lenstor=128000
  CHARACTER (LEN=:), ALLOCATABLE     :: confbuf
  ! configuration
  INTEGER, PARAMETER         :: mconf=512
  CHARACTER (LEN=8),PARAMETER:: sonprefix= 'soncal. '
  CHARACTER (LEN=8),PARAMETER:: coupprefix='coupcal.'
  CHARACTER (LEN=8),PARAMETER:: hygprefix= 'hygcal. '
  CHARACTER (LEN=8),PARAMETER:: co2prefix= 'co2cal. '
  CHARACTER (LEN=8),PARAMETER:: parprefix= 'par.    '
  CHARACTER (LEN=8),PARAMETER:: qc_prefix= 'qcconf. '
  CHARACTER (LEN=8),PARAMETER:: sccprefix= 'slowfmt.'
  CHARACTER (LEN=8),PARAMETER:: fccprefix= 'fastfmt.'
  INTEGER :: nconf,ndefault
  CHARACTER (LEN=lentok)        :: conftok(mconf),defaulttok(mconf)
  CHARACTER (LEN=lenstor)       :: confstor,defaultstor


  ! slow values definitions
  INTEGER, PARAMETER :: spp=1,srh=2,stc=3
  ! turbulence values definitions
  INTEGER, PARAMETER :: nval=7,nec=9
  INTEGER, PARAMETER :: ux=1,uy=2,uz=3,co2=4,h2o=5,ts=6,pres=7,  &
      diag_csat=8,diag_irga=9,tcoup=10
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

  !  ASCII characters
  CHARACTER (LEN=1), PARAMETER :: eot=char(3)  ! end-of-file
  CHARACTER (LEN=1), PARAMETER :: tab=char(3)  ! TAB caharacter
  ! + newline declared in ec_default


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
  FUNCTION field(fnr,line,fs,tst) result(res)
  !----------------------------------------------------------------------
  !  get field number fnr from line, using fs as field separators
  !  (tst=.true.): quitely ignore reading past line end in test mode
  !----------------------------------------------------------------------
    IMPLICIT NONE
    CHARACTER (:),allocatable             :: res
    CHARACTER (LEN=*),INTENT(IN)          :: line
    INTEGER, INTENT(IN)                   :: fnr
    CHARACTER (LEN=1),INTENT(IN),OPTIONAL :: fs
    LOGICAL,INTENT(IN),OPTIONAL           :: tst
    CHARACTER (LEN=1) :: sep
    INTEGER  :: l,il,ir,pos1,pos2,n
    LOGICAL  :: test

    pos1 = 1
    n = 0
    res=eot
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
!      CALL log_insane('field '//str(n)//' ('//str(il)//'-'//str(ir)//') "'//line(il:ir)//'"')
      IF (n == fnr) THEN
        res=line(il:ir)
!        CALL log_insane('  --> match')
      ENDIF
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
  !
    IMPLICIT NONE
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
  !----------------------------------------------------------------------
    IMPLICIT NONE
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
      i1=INDEX(full,qu)
      i2=INDEX(full,qu,.true.)
      IF (i1 >= i2) THEN
       out=trim(full)
      ELSE IF ( i2 == i1+1 ) THEN
        out=""
      ELSE
        out=full(i1+1:i2-1)
      END IF
    END IF
    unquote=out
  END FUNCTION unquote

  !----------------------------------------------------------------------
  FUNCTION upcase(str)
  !----------------------------------------------------------------------
  ! convert string to uppercase
  !----------------------------------------------------------------------
    IMPLICIT NONE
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
  FUNCTION uncomment(str) RESULT(res)
  !----------------------------------------------------------------------
  ! remove comments from line
  !----------------------------------------------------------------------
    IMPLICIT NONE
    CHARACTER (LEN=*), INTENT(IN)  :: str
    CHARACTER (LEN=:), ALLOCATABLE :: res
    CHARACTER (LEN=LEN(str))        :: line
    INTEGER :: kindex

    line=str

    ! strip old-style pre/postprocessor prefix
    kindex=INDEX(line,'//$')
    IF (kindex > 1) THEN
      line(kindex:len_trim(line)-3) =line(kindex+3:len_trim(line))//'   '
    ELSE IF (kindex == 1) THEN
      line=line(4:len_trim(line))//'   '
    END IF

    ! strip comments
    kindex=INDEX(line,cmtchar)
    IF (kindex > 1) THEN
      line=line(:kindex-1)
    ELSE IF (kindex == 1) THEN
      line=''
    END IF

    ! strip old-sytle main-config comments
    kindex=INDEX(line,'//')
    IF (kindex > 1) THEN
      line=line(:kindex-1)
    ELSE IF (kindex == 1) THEN
      line=''
    END IF
    res=trim(line)
  END FUNCTION uncomment


  !----------------------------------------------------------------------
  INTEGER FUNCTION inarr(na,arr,str,sens)
  !----------------------------------------------------------------------
  !     determine where string is contained in array
  !     return zero if not in array
  !     in : na (lenght of array arr)      : integer
  !          arr (character array)         : char*(*)
  !          str (string to search for)    : char*
  !          sens (case sensitive)         : logical
  !----------------------------------------------------------------------
    IMPLICIT NONE
    INTEGER, INTENT(IN)            :: na
    CHARACTER (LEN=*), INTENT(IN) :: arr(na)
    CHARACTER (LEN=*), INTENT(IN) :: str
    LOGICAL              :: sens
    INTEGER i
    inarr=0
    DO i=1,na
      IF (sens) THEN
        IF (trim(arr(i))==trim(str)) inarr=i
      ELSE
        IF (upcase(trim(arr(i)))==upcase(trim(str))) inarr=i
      ENDIF
    ENDDO
  END FUNCTION inarr


  !----------------------------------------------------------------------
  FUNCTION get1line(string,l) RESULT(res)
  !----------------------------------------------------------------------
    IMPLICIT NONE
    CHARACTER (LEN=*), INTENT(IN) :: string
    CHARACTER (LEN=:), ALLOCATABLE :: res
    INTEGER :: i,l
    i=index(string,newline)
    IF ( i <= 0 ) THEN
      ! string has no line break
      res=string
      l=LEN(string)
    ELSE IF (i == 1) THEN
      ! empty line
      res=''
      l=LEN(newline)
    ELSE
      ! return 1st line
      res=string(:i-1)
      l=i-1+LEN(newline)
    END IF
  END FUNCTION get1line

  !----------------------------------------------------------------------
  LOGICAL FUNCTION direxist(path,halt)
  !----------------------------------------------------------------------
  !     tests if a directory exist
  !     in : path (directory path)         : char*
  !          halt (T:abort if not exists)  : logical
  !----------------------------------------------------------------------
    IMPLICIT NONE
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
  SUBROUTINE field_append(new,stor)
  !----------------------------------------------------------------------
  ! replace field in text storage string
  ! in:    new (new text)                     : char*
  ! inout: stor (storage string)              : char(storlen)
    IMPLICIT NONE
    CHARACTER (LEN=*), INTENT(IN)           :: new
    CHARACTER (LEN=lenstor), INTENT(INOUT)  :: stor
    IF (LEN_TRIM(storchar)==0) &
      CALL log_critical('internal error (storchar has zero length)')
    IF (stor=='') THEN
      ! if only one field in storage just copy
      stor=trim(new)
    ELSE
      ! else append to new storage (that already ends with sep)
      stor=trim(stor)//storchar//trim(new)
    END IF
  END SUBROUTINE

  !----------------------------------------------------------------------
  SUBROUTINE field_replace(new,nf,stor)
  !----------------------------------------------------------------------
  ! replace field in text storage string
  ! in:    nf  (# filed to replace)           : int
  !        new (new text)                     : char*
  ! inout: stor (storage string)              : char(storlen)
    IMPLICIT NONE
    INTEGER, INTENT(IN)                      :: nf
    CHARACTER (LEN=*), INTENT(IN)           :: new
    CHARACTER (LEN=lenstor), INTENT(INOUT)  :: stor
    INTEGER :: i
    CHARACTER (LEN=LEN_TRIM(stor)) :: old,txt
    LOGICAL :: ok

    IF (LEN_TRIM(storchar)==0) &
      CALL log_critical('internal error (storchar has zero length)')
    ok=.TRUE.
    old=stor
    stor=''
    ! loop until break condition is met (string exhausted)
    DO WHILE (ok)
      i=INDEX(old,storchar)
      IF (i > 0) THEN
        ! if more than one field is left
        IF (i==nf) THEN
          ! if we ar working on the field to replace, take new value
          txt=trim(new)
        ELSE
          ! all other fields, take text before 1st separator
          IF (i==1) THEN
            txt=''
          ELSE
            txt=old(1:i-1)
          ENDIF
        ENDIF
        ! remove all chars from old storage, until 1s sperator
        old=old(i+1:)
        ! append current value to new storage
        IF (stor=='') THEN
          stor=trim(txt)//storchar
        ELSE
          stor=trim(stor)//trim(txt)//storchar
        END IF
      ELSE
        ! if only one field (left) in storage
        IF (i==nf) THEN
          ! if we are working on the field to replace, take new value
          txt=trim(new)
        ELSE
          ! all other fields, take remainder in old storage
          txt=trim(old)
        ENDIF
        IF (stor=='') THEN
          ! if only one field in storage just copy
          stor=trim(txt)
        ELSE
          ! else append to new storage (that already ends with sep)
          stor=trim(stor)//trim(txt)
        END IF
      ok=.FALSE.
      ENDIF
    END DO
  END SUBROUTINE

  !----------------------------------------------------------------------
  SUBROUTINE mergeconf(nc,ctok,cstor,nd,dtok,dstor)
  !----------------------------------------------------------------------
  !     fill configuration routine to read configutaion into buffer array
  !     inout:nc (# configration statements) : int
  !           ctok (configuration tokens)    : char*(*)
  !           cstor (config value strings)    : char*
  !     in:   nd (# default config statemts) : int
  !           dtok (default conf tokens)    : char*(*)
  !           dstor (default conf strings)    : char*
  IMPLICIT NONE
  INTEGER, INTENT(INOUT)                :: nc
  CHARACTER (LEN=lentok), INTENT(INOUT) :: ctok(mconf)
  CHARACTER (LEN=lenstor), INTENT(INOUT) :: cstor
  INTEGER, INTENT(IN)                   :: nd
  CHARACTER (LEN=lentok), INTENT(INOUT) :: dtok(mconf)
  CHARACTER (LEN=lenstor), INTENT(INOUT) :: dstor
  CHARACTER (LEN=:), ALLOCATABLE :: fval
  INTEGER i,n

  ! make sure that the current configuration contains only
  ! legal tokens, i.e. tokens that occur in the default config
  !
  DO i=1,nc
    IF (inarr(nd,dtok(1:nd),ctok(i),.FALSE.) == 0 ) THEN
      CALL log_critical('unknown configuration token: '//trim(ctok(i)))
    ELSE
      CALL log_insane('verified configuration token: '//trim(ctok(i)))
    END IF
  END DO

!  print *,trim(dstor)

  ! fill missing tokens in current configuration from default config
  !
  n=nc
  DO i=1,nd
    IF ( inarr(nc,ctok(1:nc),dtok(i),.FALSE.) == 0 ) THEN
      ! this token must be added to current config
      nc=nc+1
      ctok(nc)=dtok(i)
      !cval(nc)=dval(i)
      fval=getconf(dtok(i),nd,dtok,dstor)
      CALL field_append(fval,cstor)
!      CALL replacefield(nc,fval,cstor,storchar)
      CALL log_insane(dtok(i)//' from default ('//trim(fval)//')')
    ELSE
      CALL log_insane(dtok(i)//' from config file')
    END IF
  END DO

  IF (nd/=nc) THEN
    CALL log_critical('different number of tokens in current/default config')
  END IF

  CALL log_debug(str(n)//' of '//str(nc)//' config tokens given in config files')

  END SUBROUTINE mergeconf

   !----------------------------------------------------------------------
  SUBROUTINE buf2conf(buffer,nsome,sometok,somestor)
  !----------------------------------------------------------------------
  !     routine to read configutaion into buffer array
  !     in : buffer (text buffer)              : char*
  !     out: nsome (# configration statements) : int
  !          sometok (configuration tokens)    : char*(*)
  !          somestor(config value strings)    : char*
  !----------------------------------------------------------------------
    IMPLICIT NONE

    CHARACTER (LEN=*), INTENT(IN)    :: buffer
    INTEGER, INTENT(OUT)                   :: nsome
    CHARACTER (LEN=lentok), INTENT(OUT)   :: sometok(mconf)
    CHARACTER (LEN=lenstor), INTENT(OUT)  :: somestor


    INTEGER :: l,n,kindex,ptr,lbuf
    CHARACTER (LEN=:),ALLOCATABLE :: line,line2
    CHARACTER (LEN=lentok) :: tokline
    CHARACTER (LEN=lenstor) :: valline
    LOGICAL :: more

    !     clear arrays
    sometok=''
    somestor=''
    nsome=0
    lbuf=len_trim(buffer)

    !     read the data
    ptr=1
    DO WHILE (ptr < lbuf)
      line=''
      more=.TRUE.
      n=0
      !continuation line = "\" is last character
      DO WHILE (more)
        line2=get1line(buffer(ptr:),l)
        ptr=ptr+l
        CALL log_insane('raw:'//trim(line2))
        IF (len_trim(line2) == 0) THEN
          ! ignore empty line
          CYCLE
        ELSE
          n=n+1
          ! continuation line ?
          IF (line2(len_trim(line2):len_trim(line2)) == contchar ) THEN
            ! cut away continuation caharter and trim the rest
            line2=trim(line2(1:len_trim(line2)-1))
          ELSE
            ! stop assembling line
            more=.FALSE.
          ENDIF
          line=trim(line)//trim(line2)
        ENDIF
      ENDDO
      IF (n>1) CALL log_insane('assembled:'//trim(line))


      ! only process non-empty lines
      IF (len_trim(line) > 0) THEN
        ! find the equality sign
  !             print *,'>',trim(line),'<'
        kindex = INDEX(line, '=')
  !             print *,'>=<',kindex
        IF (kindex == 0) THEN
          CALL log_warning('no equality sign found in: '//trim(line))
          CALL log_warning('assuming an empty line')
        ELSE
          ! split into token and value
  !             print *,'>',line(:kindex-1),'||',line(kindex+1:),'<'
          tokline=trim(line(:kindex-1))
          tokline=trim(upcase(unquote(tokline)))
          valline=trim(line(kindex+1:))
          valline=trim(unquote(valline))
          CALL log_insane('>'//trim(tokline)//'<->'//trim(valline)//'<')
          ! if declaration is unique, it  put into array
          IF (inarr(nsome,sometok,tokline,.FALSE.)==0) THEN
            nsome=nsome+1
            sometok(nsome)=trim(tokline)
            IF (nsome == 1) THEN
              somestor=trim(valline)
            ELSE
              somestor=trim(somestor)//storchar//trim(valline)
            END IF
            CALL log_insane('declaration accepted')
          ELSE
            CALL log_critical('declaration '//trim(tokline)// &
                  ' repeated in configuration')
          ENDIF
        END IF
      END IF
    END DO
  END SUBROUTINE buf2conf

  !----------------------------------------------------------------------
  FUNCTION getconf(token,nsome,sometok,somestor)  RESULT(res)
  !----------------------------------------------------------------------
    IMPLICIT NONE
    CHARACTER (LEN=*), INTENT(IN) :: token
    INTEGER, INTENT(IN)            :: nsome
    CHARACTER (LEN=*), INTENT(IN) :: sometok(:)
    CHARACTER (LEN=*), INTENT(IN) :: somestor
    CHARACTER (LEN=:), ALLOCATABLE :: res
    INTEGER :: i

    i=inarr(nsome,sometok,token,.FALSE.)
    IF ( i > 0 ) THEN
      res=field(i,somestor,storchar,.FALSE.)
    ELSE
      res=''
      CALL log_critical('requested token '//trim(token)// &
                ' not found in configuration')
    ENDIF
!    CALL log_insane('getconf ('//trim(token)//') got '//str(len(res))//' chars')
  END FUNCTION getconf

  !----------------------------------------------------------------------
  SUBROUTINE file2buf(fid,buffer)
  !----------------------------------------------------------------------
  !     routine to read configutaion into text buffer
  !     in : fid (file unit)                      : int
  !     out: buffer (configuration file contents) : char*(*)
  !----------------------------------------------------------------------
    IMPLICIT NONE

    INTEGER, INTENT(IN)               :: fid
    CHARACTER (LEN=:), ALLOCATABLE, INTENT(OUT) :: buffer

    INTEGER, PARAMETER :: minc=2

    INTEGER :: i,iinc,IOSTAT
    INTEGER :: infid(minc)
    CHARACTER (LEN=:), ALLOCATABLE :: line
    CHARACTER (LEN=255) :: parmdir
    CHARACTER (LEN=255) :: incfile(minc)
    CHARACTER (LEN=512) :: dumstring
    CHARACTER (LEN=1) :: ch

    !     clear arrays
    buffer=''
    iinc=1
    DO i = 1,minc
      infid(i)=0
      incfile(i)=''
    END DO
    infid(1)=fid
    incfile(1)='-'

    !     read the data
    CALL log_insane('reading conf file from unit '//str(fid))
    DO WHILE (iinc > 0)
    !      after reading the main config process included files
      IF (iinc > 1) THEN
        IOSTAT=0
        dumstring=''
        IF (len_trim(parmdir) > 0) THEN
          dumstring = trim(parmdir)//'/'//trim(incfile(iinc))
        END IF
        OPEN(infid(iinc),FILE=dumstring, STATUS='old', IOSTAT=IOSTAT)
        IF (IOSTAT /= 0) THEN
          CALL log_critical('include file not found: '//trim(dumstring))
        ELSE
          CALL log_verbose(' including file '//trim(dumstring))
        END IF
      END IF

    !      process the input
      iostat=0
      DO WHILE (iostat == 0)
        ! read line of arbitrary lenght: read single chars
        ! in non-advancing mode until EOR event occurs
        ! then reset iostat to 0 (OK) and process line
        line=''
        DO WHILE (iostat ==0)
          READ (infid(iinc),'(a)',ADVANCE='NO',IOSTAT=iostat) ch
          IF (iostat==0) line=line//ch
        ENDDO
        IF (iostat==IOSTAT_EOR) iostat=0
        IF (iostat == 0) THEN
          IF (len_trim(line)>60) THEN
            CALL log_insane('reading line: '//line(1:60)//'...')
          ELSE
            CALL log_insane('reading line: '//trim(line))
          END IF
    !     remove comments
          line=uncomment(line)
          IF (len_trim(line)>60) THEN
            CALL log_insane('uncommented : '//line(1:60)//'...')
          ELSE
            CALL log_insane('uncommented : '//trim(line))
          END IF
    !     only process non-empty lines
          IF (len_trim(line) > 0) THEN
    !       add line to buffer
            buffer=trim(buffer)//trim(line)//newline
            CALL log_insane('current buffer length: '//str(len_trim(buffer)))
          END IF

    !     remember includes and where the are stored
          dumstring=trim(line)
          IF ( upcase(dumstring(1:7))=='INCLUDE' ) THEN
            IF (iinc >= 2) THEN
              CALL log_critical ('ERROR: includes are not allowed '//  &
                  'in included files: '//trim(incfile(iinc)) )
            ELSE
              ! get filename from the portion of the line behind 'include'
              dumstring=dumstring(8:)
              ! bail out if there is nothing
              IF (len_trim(dumstring)>0) THEN
                iinc=iinc+1
                ! skip leading whitespace and '='
                DO WHILE ((dumstring(1:1)=='=' &
                       .OR.dumstring(1:1)==' ' &
                       .OR.dumstring(1:1)=='\t') &
                       .AND.len_trim(dumstring)>1)
                  dumstring=dumstring(2:)
                ENDDO
                incfile(iinc) = trim(dumstring)
                CALL get_lun(infid(iinc))
    !            write (*,*) 'info: including :',trim(incfile(iinc))
                EXIT
              ENDIF
            END IF
          ENDIF
        ELSE
          CLOSE(infid(iinc))
          CALL log_verbose(' end of include '//trim(incfile(iinc)))
          iinc=iinc-1
        END IF
      END DO
    END DO

  END SUBROUTINE file2buf

  !----------------------------------------------------------------------
  SUBROUTINE getcalconfig(calfile,path,nsome,sometok,somestor, &
                           prefix,calpar,calval)
  use ec_nan
  IMPLICIT NONE
  CHARACTER (LEN=*),INTENT(IN)  :: calfile,path
  INTEGER, INTENT(IN)            :: nsome
  CHARACTER (LEN=*), INTENT(IN) :: sometok(:)
  CHARACTER (LEN=*), INTENT(IN) :: somestor
  CHARACTER (LEN=*),INTENT(IN)  :: prefix
  CHARACTER (LEN=*),INTENT(IN)  :: calpar
  REAL, INTENT(OUT)              :: calval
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
      string=getconf(pattern,nsome,sometok,somestor)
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




!----------------------------------------------------------------------
  !
  SUBROUTINE logging(text,code)
  !
  !----------------------------------------------------------------------
  !
  !     takes the name of the calling routine (who), notification (text)
  !     and exit code (code, default=0)
  !     terminates the program showing the error message
  !     unless code is 0, then a user info is issued to stdout
  !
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
      CALL EXIT(1)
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
