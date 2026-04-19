-- ***************************************************************************
--                      Blastfield - Blastfield
--
--           Copyright (C) 2026 By Ulrik Hørlyk Hjort
--
-- Permission is hereby granted, free of charge, to any person obtaining
-- a copy of this software and associated documentation files (the
-- "Software"), to deal in the Software without restriction, including
-- without limitation the rights to use, copy, modify, merge, publish,
-- distribute, sublicense, and/or sell copies of the Software, and to
-- permit persons to whom the Software is furnished to do so, subject to
-- the following conditions:
--
-- The above copyright notice and this permission notice shall be
-- included in all copies or substantial portions of the Software.
--
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
-- EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
-- MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
-- NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE
-- LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION
-- OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION
-- WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
-- ***************************************************************************

with Ada.Characters.Handling;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Text_IO;
with Blastfield_Game;

procedure Blastfield is
   use Ada.Characters.Handling;
   use Ada.Strings;
   use Ada.Strings.Fixed;
   use Ada.Text_IO;
   use Blastfield_Game;

   Game : Game_State;

   procedure Print_Help is
   begin
      Put_Line ("Commands:");
      Put_Line ("  r ROW COL   reveal a cell");
      Put_Line ("  f ROW COL   add or remove a flag");
      Put_Line ("  n           start a new game");
      Put_Line ("  h           show this help");
      Put_Line ("  q           quit");
   end Print_Help;

   procedure Skip_Spaces (Line : String; Position : in out Natural) is
   begin
      while Position <= Line'Last and then Line (Position) = ' ' loop
         Position := Position + 1;
      end loop;
   end Skip_Spaces;

   function Read_Token (Line : String; Position : in out Natural) return String is
      Start : Natural;
   begin
      --  Commands are parsed with a tiny space-delimited tokenizer to keep
      --  the interface dependency-free and easy to extend.
      Skip_Spaces (Line, Position);

      if Position > Line'Last then
         return "";
      end if;

      Start := Position;
      while Position <= Line'Last and then Line (Position) /= ' ' loop
         Position := Position + 1;
      end loop;

      return Line (Start .. Position - 1);
   end Read_Token;

   function Read_Integer
     (Line : String; Position : in out Natural; Value : out Integer) return Boolean
   is
      Token : constant String := Read_Token (Line, Position);
   begin
      if Token'Length = 0 then
         return False;
      end if;

      Value := Integer'Value (Token);
      return True;
   exception
      when Constraint_Error =>
         return False;
   end Read_Integer;

   function Game_Over (Game : Game_State) return Boolean is
   begin
      return Status (Game) /= In_Progress;
   end Game_Over;

   Line_Buffer : String (1 .. 200);
   Last        : Natural;
begin
   Reset (Game);

   Put_Line ("Blastfield");
   Put_Line ("Clear the field without stepping on a hidden charge.");
   Put_Line ("The first reveal is always safe.");
   Print_Help;

   loop
      New_Line;
      Put (Render (Game, Show_All => Game_Over (Game)));

      case Status (Game) is
         when In_Progress =>
            Put_Line
              ("Mines estimate: "
               & Trim (Integer'Image (Remaining_Mines (Game)), Left));
         when Won =>
            Put_Line ("You cleared the blastfield. Press n for a new game or q to quit.");
         when Lost =>
            Put_Line ("Boom. Press n for a new game or q to quit.");
      end case;

      Put ("> ");
      Get_Line (Line_Buffer, Last);

      declare
         --  Trim once, then walk the line with Cursor as each token is read.
         Line    : constant String := Trim (Line_Buffer (1 .. Last), Both);
         Cursor  : Natural := 1;
         Command : constant String := To_Lower (Read_Token (Line, Cursor));
         Row     : Integer;
         Col     : Integer;
      begin
         if Command'Length = 0 then
            null;
         elsif Command = "q" or else Command = "quit" then
            exit;
         elsif Command = "h" or else Command = "help" then
            Print_Help;
         elsif Command = "n" or else Command = "new" then
            Reset (Game);
         elsif Command = "r" or else Command = "reveal" then
            if not Read_Integer (Line, Cursor, Row)
              or else not Read_Integer (Line, Cursor, Col)
            then
               Put_Line ("Use: r ROW COL");
            elsif not Is_In_Bounds (Row, Col) then
               Put_Line ("That cell is outside the board.");
            elsif Game_Over (Game) then
               Put_Line ("Start a new game with n first.");
            else
               Reveal (Game, Positive (Row), Positive (Col));
            end if;
         elsif Command = "f" or else Command = "flag" then
            if not Read_Integer (Line, Cursor, Row)
              or else not Read_Integer (Line, Cursor, Col)
            then
               Put_Line ("Use: f ROW COL");
            elsif not Is_In_Bounds (Row, Col) then
               Put_Line ("That cell is outside the board.");
            elsif Game_Over (Game) then
               Put_Line ("Start a new game with n first.");
            else
               Toggle_Flag (Game, Positive (Row), Positive (Col));
            end if;
         else
            Put_Line ("Unknown command. Type h for help.");
         end if;
      end;
   end loop;

   Put_Line ("Bye.");
end Blastfield;
