*******************************************************************************************************
* Version number on this module is following the version number of the 6amMart version.			*
*******************************************************************************************************
PLEASE BACKUP THESE 4 FILES:

/app/CentralLogics/helpers.php
/app/CentralLogics/sms_module.php
/app/Http/Controllers/Admin/BusinessSettingsController.php
/resources/views/admin-views/business-settings/fcm-config.blade.php

Installation:
============
Go to your 6amMart root installation and extract the "extract-this-to-6ammart-root.zip"
this will overwrite the originals that you have just backed up.

ATTENTION!!!!
=============
In order to show the MODIFIED "Notification Settings" page, You will need to clear cache.
If 6amMart does not have clear-cache button, then do this:
- open file manager, browse to /storage/framework/views/ folder
- delete all files in there

How to use:
==========
1. Go to (SYSTEM MANAGEMENT) menu "3rd party & configurations" >> "Firebase Notification" >> "Firebase Configuration"
2. Fill TOKEN (get it from arrocy.com)
3. Click "Submit" to save the settings

How to custom the message:
=========================
1. Go to (SYSTEM MANAGEMENT) menu "3rd party & configurations" >> "Firebase Notification" >> "Push Notification"
2. Edit the default messages

