c**********************************************************************
      module ec_foot
      use ec_common, only: kappa
      use miller

      contains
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
      end module ec_foot
