c----------------------------------------------------------------------
      module ec_common
c----------------------------------------------------------------------

      character(len=*), parameter :: version='0.1.135'

c slow values definitions
      integer,parameter :: spp=1,srh=2,stc=3
c turbulence values definitions
      integer,parameter :: nval=7
      integer,parameter ::
     &           ux=1,uy=2,uz=3,co2=4,h2o=5,ts=6,pres=7,
     &           diag_csat=8,diag_irga=9
      character(len=3),parameter::
     &  val(nval)=(/'ux_','uy_','uz_','co2','h2o','ts_','prs'/)
c prepropresscor tests definitions
      integer,parameter::
     &          spk=1 ,res=2 ,drp=3 ,lim=4 ,mom=5 ,dis=6 ,nst=7 ,lag=8
     &         ,chr=9 ,mad=10,fws=11,cot=12,bet=13,vst=14,ftu=15,srv=16
     &         ,cmx=17
      integer,parameter :: ntst=17
      character(len=3),parameter::
     &  tst(ntst)=(/'spk','res','drp','lim','mom','dis','nst','lag'
     &             ,'chr','mad','fws','cot','bet','vst','ftu','srv'
     &             ,'cmx'/)
c quality measures definitions
      integer,parameter :: nqm=27
      integer,parameter::
     &           qmnan=1,qmspk=2,qmebi=3,qmcon=4,qmskw=5,qmkrt=6
     &          ,qmtrs=7,qmvrn=8,qmred=9,qmrnu=10,qmrnv=11
     &          ,qmrns=12,qmlag=13,qmcsp=14,qmrat=15,qmmsp=16,qmfwd=17
     &          ,qmtrd=18,qmbdv=19,qmbpp=20,qmbpq=21,qmbpi=22,qmbpx=23
     &          ,qmvst=24,qmftu=25,qmsrv=26,qmcmx=27
      character(len=5),parameter::
     &  qmn(nqm)=(/'qmnan','qmspk','qmebi','qmcon','qmskw','qmkrt'
     &          ,'qmtrs','qmvrn','qmred','qmrnu','qmrnv'
     &          ,'qmrns','qmlag','qmcsp','qmrat','qmmsp','qmfwd'
     &          ,'qmtrd','qmbdv','qmbpp','qmbpq','qmbpi','qmbpx'
     &          ,'qmvst','qmftu','qmsrv','qmcmx'/)

c postprocessor tests definitions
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
      integer,parameter :: nq2=7
      integer,parameter::
     &           qmmnw=1,qmitu=2,qmitw=3,qmitq=4,qmitt=5
     &          ,qmfkf=6,qmfkx=7
      character(len=5),parameter::
     &  q2n(nq2)=(/'qmmnw','qmitu','qmitw','qmitq','qmitt'
     &            ,'qmfkf','qmfkx'/)


c physical constants
      real, parameter ::
     &           cp = 1004.
     &          ,g = 9.81
     &          ,kappa = 0.4
     &          ,L_v = 2.50E6
     &          ,pnull= 100000.
     &          ,R_L = 287.
     &          ,omega=7.2921E-5      ! earth rotation frequence
     &          ,Pi=3.141592654
     &          ,deg2rad=Pi/180.


c----------------------------------------------------------------------
      contains
c----------------------------------------------------------------------
      character(len=512) function file(full)
c
c pretty-print filenames without path
c
      character(len=512) full
      if (index(full,'/').eq.0) then
        file=trim(full)
      else
        file=full((index(full,'/',.true.)+1):len_trim(full))
      endif
      end function file
c----------------------------------------------------------------------
      character(len=512) function unquote(full)
c
c remove quotes enclosing a string
c
      character(len=512) full,out
      character(len=1) qu
      integer i1,i2
      if (index(full,"'").eq.0.and.index(full,'"').eq.0) then
        out=trim(full)
      else
        if (index(full,"'").gt.0) then
          qu="'"
        else
          qu='"'
        endif
        i1=index(full,qu)+1
        if (index(full(1:len_trim(full)),qu).gt.0) then
          i2=index(full,qu,.true.)-1
          out=full(i1:i2)
        else
          out=trim(full)
        endif
      endif
      unquote=out
      end function unquote
c----------------------------------------------------------------------
      subroutine getcalconfig(calfile,calpar,calval)
      use ec_nan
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
      end module ec_common
