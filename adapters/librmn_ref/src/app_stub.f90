! Minimal stubs for librmn standalone reference build (app logging + OpenMP lock + getenvc).
module app
  implicit none
  integer, parameter :: APP_LIBRMN   = 0
  integer, parameter :: APP_ERROR    = 1
  integer, parameter :: APP_WARNING  = 2
  integer, parameter :: APP_INFO     = 3
  integer, parameter :: APP_DEBUG    = 4
  integer, parameter :: APP_VERBATIM = 5
  character(len=1024) :: app_msg = ""
contains
  subroutine lib_log(lib, level, msg)
    integer, intent(in) :: lib, level
    character(len=*), intent(in) :: msg
    ! No-op in standalone reference oracle
  end subroutine lib_log
end module app

subroutine set_user_lock(owner_thread, lock)
  implicit none
  integer, intent(inout) :: owner_thread
  logical, intent(in) :: lock
  ! Single-threaded oracle adapter: no-op
end subroutine set_user_lock

subroutine getenvc(name, val)
  implicit none
  character(len=*), intent(in) :: name
  character(len=*), intent(out) :: val
  integer :: status
  val = " "
  call get_environment_variable(trim(name), val, status=status)
end subroutine getenvc
