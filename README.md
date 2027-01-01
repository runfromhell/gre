# GRE Tunnel Manager

اسکریپت ساده و سریع برای راه‌اندازی و حذف تونل GRE بین سرور ایران و خارج روی لینوکس (Ubuntu/Debian).

## امکانات
- نصب تونل GRE برای سرور ایران و خارج
- پاک‌سازی کامل تونل و قوانین `iptables` بدون نیاز به ریستارت
- بدون وابستگی اضافی

## نحوه اجرا (تک‌خطی)

```bash
bash <(curl -sSL [https://raw.githubusercontent.com/runfromhell/gre/main/gre.sh](https://raw.githubusercontent.com/runfromhell/gre/main/gre.sh))
