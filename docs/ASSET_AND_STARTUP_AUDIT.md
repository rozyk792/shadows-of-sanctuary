# Audyt zasobów i uruchamiania (wersja 1.0.4)

## Stan
- README projektu stwierdza, że binarne grafiki, modele i dźwięki nie są w repozytorium.
- Pliki `.png.import` są metadanymi importu, **nie** zastępują oryginalnych `.png`.
- Nie dodawaj kluczy `.keystore`, `.jks` ani danych prywatnych do repozytorium.
- Ten dokument i skrypt to przygotowanie do testu; nie oznaczają pomyślnego uruchomienia gry.

## Krok 1: uzupełnienie zasobów
Odzyskaj **oryginalne** pliki projektu z narzędzia, które wygenerowało grę, lub z własnej kopii. Umieść je pod ścieżkami `res://` oczekiwanymi przez sceny i skrypty. Nie zastępuj cudzych plików losowymi grafikami. Weryfikuj prawa do użycia zasobów.

## Krok 2: audyt ścieżek
Z katalogu projektu uruchom `python3 tools/check_project_assets.py .`.
Skrypt zgłasza brakujące ścieżki `res://` zapisane dosłownie w tekstowych plikach projektu. Nie wykrywa wszystkich dynamicznych odwołań.

## Krok 3: import i test uruchomienia
W środowisku z właściwą wersją edytora Godot wykonaj:

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --quit-after 120
```

Sprawdź kod zakończenia i log błędów. Test bez okna nie zastępuje testu sterowania, renderingu ani APK na prawdziwym telefonie.

## Krok 4: Android
Dopiero po udanym imporcie i uruchomieniu projektu sprawdź w edytorze preset `Android (APK)`, zależności wtyczki reklam, podpisywanie oraz eksport debug APK. Przetestuj instalację, menu, rozgrywkę i wznowienie na urządzeniu.

## Kryteria ukończenia
- [ ] Brak niezamierzonych brakujących zasobów
- [ ] Import Godot bez błędów
- [ ] Menu i scena gry uruchamiają się bez błędów
- [ ] Sterowanie dotykowe działa
- [ ] APK instaluje się i działa na Androidzie
