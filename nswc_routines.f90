module nswc_routines

contains

SUBROUTINE locpt (x0, y0, x, y, n, l, m)
!
!**********************************************************************
!
!! LOCPT locates a point inside, on, or outside a closed polygonal path
!
!
!     given a polygonal line connecting the vertices (x(i),y(i))
!     (i = 1,...,n) taken in this order. it is assumed that the
!     polygonal path is a loop, where (x(n),y(n)) = (x(1),y(1))
!     or there is an arc from (x(n),y(n)) to (x(1),y(1)).
!
!     (x0,y0) is an arbitrary point and l and m are variables.
!     l and m are assigned the following values ...
!
!        l = -1   if (x0,y0) is outside the polygonal path
!        l =  0   if (x0,y0) lies on the polygonal path
!        l =  1   if (x0,y0) is inside the polygonal path
!
!     m = 0 if (x0,y0) is on or outside the path. if (x0,y0)
!     is inside the path then m is the winding number of the
!     path around the point (x0,y0).
!
implicit none

real, intent(in)     :: x0,y0,x(:),y(:)
integer, intent(in)  :: n
integer, intent(out) :: l,m

integer :: i,n0
real    :: angle,eps,pi,pi2,sum,theta,theta1,thetai,tol,u,v

eps = EPSILON(1.0)

!-----------------------------------------------------------------------
n0 = n
IF (x(1) == x(n) .AND. y(1) == y(n)) n0 = n - 1
pi = ATAN2(0.0, -1.0)
pi2 = 2.0*pi
tol = 4.0*eps*pi
l = -1
m = 0

u = x(1) - x0
v = y(1) - y0
IF (u == 0.0 .AND. v == 0.0) GO TO 20
IF (n0 < 2) RETURN
theta1 = ATAN2(v, u)

sum = 0.0
theta = theta1
DO i = 2, n0
  u = x(i) - x0
  v = y(i) - y0
  IF (u == 0.0 .AND. v == 0.0) GO TO 20
  thetai = ATAN2(v, u)

  angle = ABS(thetai - theta)
  IF (ABS(angle - pi) < tol) GO TO 20
  IF (angle > pi) angle = angle - pi2
  IF (theta > thetai) angle = -angle
  sum = sum + angle
  theta = thetai
END DO

angle = ABS(theta1 - theta)
IF (ABS(angle - pi) < tol) GO TO 20
IF (angle > pi) angle = angle - pi2
IF (theta > theta1) angle = -angle
sum = sum + angle

!     SUM = 2*PI*M WHERE M IS THE WINDING NUMBER

m = INT(ABS(sum)/pi2 + 0.2)
IF (m == 0) RETURN
l = 1
IF (sum < 0.0) m = -m
RETURN

!     (X0, Y0) IS ON THE BOUNDARY OF THE PATH

20 l = 0
RETURN
END SUBROUTINE locpt

end module nswc_routines
