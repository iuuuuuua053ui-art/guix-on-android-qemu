;; Guix System config: Sway + Emacs on top of the stock image config.
;; Reads the stock /etc/config.scm, removes the XFCE desktop and the SLiM
;; login manager, and adds sway, swaybg, fuzzel and emacs-pgtk.
;; Run as root inside the VM:  guix system reconfigure /root/config-sway.scm
(use-modules (gnu) (srfi srfi-1))
(use-service-modules base desktop xorg)
(use-package-modules wm emacs xdisorg package-management)

;; The stock configuration that ships on the image. Do not edit it.
(define base (load "/etc/config.scm"))

(operating-system
  (inherit base)
  (packages (append (list sway swaybg fuzzel emacs-pgtk) (operating-system-packages base)))
  (services
   (modify-services
       (remove (lambda (s) (memq (service-kind s) (list xfce-desktop-service-type slim-service-type))) (operating-system-user-services base))
     ;; Use the stock guix package instead of pulling a new one from Git.
     (guix-service-type config =>
                        (guix-configuration (inherit config) (guix guix))))))
