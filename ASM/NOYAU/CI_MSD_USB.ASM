;projet de tache autonome qui finirait d'initialiser les disques usb

mov dword[ad_zdc],"CI_M"
mov dword[ad_zdc+4],"SD_U"
mov dword[ad_zdc+8],"SB  "
xor ecx,ecx
mov eax,
mov cl,[usb_adresse]
mov edx,ad_zdc+11
int 61h

mov esi,debut_ci_msd_usb
mov ecx,fin_ci_msd_usb-debut_ci_msd_usb
jmp creation_tache_interne

debut_ci_msd_usb:
include "CI_MSD_USB.ASM"
fin_ci_msd_usb:























ci_msd_usb_taille equ 4096


;change la taille de la zone mémoire
mov al,8
mov dx,sel_dat1
mov ecx,ci_msd_usb_taille
int 61h
cmp eax,0
jne erreur_ci_msd_usb

mov ax,sel_dat1
mov ds,ax
mov es,ax


push edx
push edi
xor edx,edx
mov dl,[edi+2]
;prépare la commande
mov byte[usb_commande],0A1h   ;bmRequestType
mov byte[usb_commande+1],0FEh ;bRequest (ici get max LUN)
mov word[usb_commande+2],0    ;wValue
mov word[usb_commande+4],dx   ;wIndex
mov word[usb_commande+6],1    ;wLength 
;envoie la commande
mov al,[usb_adresse] ;adresse
mov ah,0 ;endpoint
mov edx,usb_commande
mov edi,usb_commande
call sfusb_commande;????????????????????????????????????????????????????????????????????
pop edi
pop edx
cmp eax,0
je maxlun1_config_bulkonly_usb
mov byte[usb_commande],0 
maxlun1_config_bulkonly_usb:
cmp byte[usb_commande],0FFh 
jne maxlun2_config_bulkonly_usb
mov byte[usb_commande],0 
maxlun2_config_bulkonly_usb:


mov esi,edi
xor ecx,ecx
mov cl,[esi]
add esi,ecx

cmp byte[esi+1],5
jne suite_active_config_usb
cmp byte[esi+3],2
jne suite_active_config_usb
mov al,[esi+2]

mov cl,[esi]
add esi,ecx

cmp byte[esi+1],5
jne suite_active_config_usb
cmp byte[esi+3],2
jne suite_active_config_usb
mov ah,[esi+2]

test ah,80h
jz @f
xchg al,ah
@@:
test ah,80h
jnz suite_active_config_usb
and ax,0F0Fh

mov ch,[usb_adresse]
mov cl,[usb_commande] 
mov dl,[edi+2] ;al=endpoint in ah=endpoint out cl=nb max de Lun ch=adresse dl=N° d'interface
mov esi,ad_desc_clef_usb 




boucle_config_bulkonly_usb:
cmp byte[esi+dlu_type],0
je ok_config_bulkonly_usb
add esi,64
cmp esi,ad_desc_clef_usb+nb_desc_clef_usb*64
jne boucle_config_bulkonly_usb
jmp suite_active_config_usb

ok_config_bulkonly_usb:
mov byte[esi+dlu_type],1 ;code clef usb protocole bulk-only et commande scsi
mov [esi+dlu_endpin],al
mov [esi+dlu_endpout],ah
mov [esi+dlu_lun],cl
mov [esi+dlu_adresse],ch
mov [esi+dlu_interface],dl
mov byte[esi+dlu_nboct],9  ;on vas supposer que les périphérique ont des secteur de 512 octet 
mov dword[esi+dlu_msb_ad],0


;met a jour les partition du disque
pushad
mov ecx,esi
sub ecx,ad_desc_clef_usb
shr ecx,6
add ecx,40h
mov ch,cl



mov edi,usb_commande
mov eax,10
int 64h

mov eax,12
int 64h
popad

cmp cl,0
je suite_active_config_usb
dec cl
jmp boucle_config_bulkonly_usb


int 60h



;************************************
erreur_ci_msd_usb:
push eax

mov al,13
mov ah,0
mov ecx,3
mov edx,ci_msd_usb_zone_tampon
int 61h
mov al,6
int 61h

mov al,3
mov edx,ci_msd_usb_zone_tampon
int 61h
mov al,6
int 61h

mov word[ci_msd_usb_zone_tampon],0D22h  ;" puis CR
pop ecx
mov al,13
mov ah,1
mov edx,ci_msd_usb_zone_tampon+2
int 61h
mov al,6
mov edx,ci_msd_usb_zone_tampon
int 61h

mov word[ci_msd_usb_tampon],0017h  ;fin de couleur
mov al,6
mov edx,ci_msd_usb_zone_tampon
int 61h

int 60h