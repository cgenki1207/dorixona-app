unit uNumberToWords;

interface

function NumberToWordsUz(N: Int64): string;
function AmountToTextUz(N: Int64): string;

implementation

uses System.SysUtils;

const
  ONES: array[0..19] of string = (
    '', 'bir', 'ikki', 'uch', 'to''rt', 'besh', 'olti', 'yetti', 'sakkiz', 'to''qqiz',
    'o''n', 'o''n bir', 'o''n ikki', 'o''n uch', 'o''n to''rt', 'o''n besh',
    'o''n olti', 'o''n yetti', 'o''n sakkiz', 'o''n to''qqiz'
  );
  TENS: array[2..9] of string = (
    'yigirma', 'o''ttiz', 'qirq', 'ellik',
    'oltmish', 'yetmish', 'sakson', 'to''qson'
  );

function NumberToWordsUz(N: Int64): string;
var
  Billions, Millions, Thousands, Hundreds, Remainder: Int64;

  function ThreeDigits(Num: Int64): string;
  var H, T, O: Integer;
  begin
    Result := '';
    H := Num div 100;
    Remainder := Num mod 100;
    T := Remainder div 10;
    O := Remainder mod 10;

    if H > 0 then
      Result := ONES[H] + ' yuz';

    if Remainder < 20 then
    begin
      if ONES[Remainder] <> '' then
        Result := Trim(Result + ' ' + ONES[Remainder]);
    end
    else
    begin
      if T >= 2 then
        Result := Trim(Result + ' ' + TENS[T]);
      if O > 0 then
        Result := Trim(Result + ' ' + ONES[O]);
    end;
  end;

begin
  if N = 0 then begin Result := 'nol'; Exit; end;

  Result := '';
  Billions := N div 1000000000;
  N := N mod 1000000000;
  Millions := N div 1000000;
  N := N mod 1000000;
  Thousands := N div 1000;
  N := N mod 1000;

  if Billions > 0 then
    Result := Trim(Result + ' ' + ThreeDigits(Billions) + ' milliard');
  if Millions > 0 then
    Result := Trim(Result + ' ' + ThreeDigits(Millions) + ' million');
  if Thousands > 0 then
    Result := Trim(Result + ' ' + ThreeDigits(Thousands) + ' ming');
  if N > 0 then
    Result := Trim(Result + ' ' + ThreeDigits(N));
end;

function AmountToTextUz(N: Int64): string;
begin
  Result := NumberToWordsUz(N) + ' so''m';
end;

end.
