(in-package #:cl-microvm-packager)

(defun image-ref (system version)
  "GHCR name of the image EMIT-IMAGE builds for SYSTEM at VERSION."
  (format nil "ghcr.io/egao1980/cl-microvm/~(~A~):~A" system version))

(defun %process-backend ()
  "The bound PROCESS-PROTOCOL:*PROCESS-BACKEND*, else a PROCESS-BACKEND-UIOP one."
  (or process-protocol:*process-backend*
      (process-backend-uiop:make-uiop-process-backend)))

(defun emit-image (&key system project tag (base "cl-microvm:sbcl-2.6.7"))
  "Run scripts/emit-image.sh through PROCESS-PROTOCOL:RUN. Deps are resolved
inside the linux builder, not on the host. The script's output goes to
*STANDARD-OUTPUT*, its stderr to *ERROR-OUTPUT* (both UTF-8). A non-zero exit
signals PROCESS-PROTOCOL:PROCESS-ERROR."
  (check-type system string)
  (let* ((dir (uiop:ensure-directory-pathname project))
         (script (asdf:system-relative-pathname "cl-microvm-packager" "scripts/emit-image.sh"))
         (argv (list (namestring script)
                     system
                     (namestring dir)
                     (or tag "")
                     base)))
    (multiple-value-bind (code output errors)
        (process-protocol:run argv :backend (%process-backend)
                                   :output :string
                                   :error-output :string)
      (write-string output)
      (finish-output)
      (write-string errors *error-output*)
      (finish-output *error-output*)
      (unless (eql code 0)
        (error 'process-protocol:process-error
               :command argv
               :message (format nil "emit-image.sh exited with ~a" code)))
      (or (loop for line in (uiop:split-string output :separator '(#\Newline))
                when (uiop:string-prefix-p "ref " line)
                  return (subseq line 4))
          (image-ref system "see-build-log")))))
