-- ***************************************************************************
--                      Blastfield - Blastfield_Game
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

with Ada.Numerics.Discrete_Random;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;

package body Blastfield_Game is
   use Ada.Strings;
   use Ada.Strings.Fixed;
   use Ada.Strings.Unbounded;

   package Row_Random is new Ada.Numerics.Discrete_Random (Row_Range);
   package Col_Random is new Ada.Numerics.Discrete_Random (Col_Range);

   Row_Generator : Row_Random.Generator;
   Col_Generator : Col_Random.Generator;

   function Status (Game : Game_State) return Status_Kind is
   begin
      return Game.Status_Value;
   end Status;

   function Is_In_Bounds (Row, Col : Integer) return Boolean is
   begin
      return Row in Row_Range'First .. Row_Range'Last
        and then Col in Col_Range'First .. Col_Range'Last;
   end Is_In_Bounds;

   procedure Reset (Game : out Game_State) is
      Empty_Cell : constant Cell_State :=
        (Has_Mine => False, Revealed => False, Flagged => False, Neighbor_Mines => 0);
   begin
      Game :=
        (Board =>
           (others =>
              (others => Empty_Cell)),
         Status_Value => In_Progress,
         Mines_Placed => False,
         Revealed_Safe_Cells => 0);
   end Reset;

   function Is_Safe_Zone
     (Row, Col : Integer; Safe_Row, Safe_Col : Row_Range) return Boolean
   is
   begin
      return abs (Row - Integer (Safe_Row)) <= 1
        and then abs (Col - Integer (Safe_Col)) <= 1;
   end Is_Safe_Zone;

   function Adjacent_Mine_Count
     (Game : Game_State; Row : Row_Range; Col : Col_Range) return Natural
   is
      Count : Natural := 0;
   begin
      for Row_Offset in -1 .. 1 loop
         for Col_Offset in -1 .. 1 loop
            if Row_Offset = 0 and then Col_Offset = 0 then
               null;
            else
               declare
                  Neighbor_Row : constant Integer := Integer (Row) + Row_Offset;
                  Neighbor_Col : constant Integer := Integer (Col) + Col_Offset;
               begin
                  if Is_In_Bounds (Neighbor_Row, Neighbor_Col)
                    and then
                      Game.Board
                        (Row_Range (Neighbor_Row), Col_Range (Neighbor_Col)).Has_Mine
                  then
                     Count := Count + 1;
                  end if;
               end;
            end if;
         end loop;
      end loop;

      return Count;
   end Adjacent_Mine_Count;

   procedure Update_Neighbor_Counts (Game : in out Game_State) is
   begin
      for Row in Row_Range loop
         for Col in Col_Range loop
            if Game.Board (Row, Col).Has_Mine then
               Game.Board (Row, Col).Neighbor_Mines := 0;
            else
               Game.Board (Row, Col).Neighbor_Mines :=
                 Adjacent_Mine_Count (Game, Row, Col);
            end if;
         end loop;
      end loop;
   end Update_Neighbor_Counts;

   procedure Place_Mines
     (Game : in out Game_State; Safe_Row : Row_Range; Safe_Col : Col_Range)
   is
      Placed : Natural := 0;
      Row    : Row_Range;
      Col    : Col_Range;
   begin
      --  Keep the first revealed cell and its immediate neighbors mine-free
      --  so the opening move always gives the player room to start.
      while Placed < Mine_Count loop
         Row := Row_Random.Random (Row_Generator);
         Col := Col_Random.Random (Col_Generator);

         if not Game.Board (Row, Col).Has_Mine
           and then not Is_Safe_Zone (Integer (Row), Integer (Col), Safe_Row, Safe_Col)
         then
            Game.Board (Row, Col).Has_Mine := True;
            Placed := Placed + 1;
         end if;
      end loop;

      Game.Mines_Placed := True;
      Update_Neighbor_Counts (Game);
   end Place_Mines;

   procedure Check_For_Win (Game : in out Game_State) is
      Safe_Cell_Total : constant Natural := (Width * Height) - Mine_Count;
   begin
      if Game.Status_Value = In_Progress
        and then Game.Revealed_Safe_Cells = Safe_Cell_Total
      then
         Game.Status_Value := Won;
      end if;
   end Check_For_Win;

   procedure Reveal_Region
     (Game : in out Game_State; Row : Row_Range; Col : Col_Range)
   is
   begin
      if Game.Board (Row, Col).Revealed or else Game.Board (Row, Col).Flagged then
         return;
      end if;

      if Game.Board (Row, Col).Has_Mine then
         Game.Board (Row, Col).Revealed := True;
         Game.Status_Value := Lost;
         return;
      end if;

      Game.Board (Row, Col).Revealed := True;
      Game.Revealed_Safe_Cells := Game.Revealed_Safe_Cells + 1;

      if Game.Board (Row, Col).Neighbor_Mines /= 0 then
         return;
      end if;

      --  Empty cells expand outward until the wave reaches numbered cells.
      for Row_Offset in -1 .. 1 loop
         for Col_Offset in -1 .. 1 loop
            if Row_Offset = 0 and then Col_Offset = 0 then
               null;
            else
               declare
                  Neighbor_Row : constant Integer := Integer (Row) + Row_Offset;
                  Neighbor_Col : constant Integer := Integer (Col) + Col_Offset;
               begin
                  if Is_In_Bounds (Neighbor_Row, Neighbor_Col)
                    and then
                      not Game.Board
                        (Row_Range (Neighbor_Row), Col_Range (Neighbor_Col)).Has_Mine
                  then
                     Reveal_Region
                       (Game,
                        Row_Range (Neighbor_Row),
                        Col_Range (Neighbor_Col));
                  end if;
               end;
            end if;
         end loop;
      end loop;
   end Reveal_Region;

   procedure Reveal (Game : in out Game_State; Row, Col : Positive) is
      Board_Row : constant Row_Range := Row_Range (Row);
      Board_Col : constant Col_Range := Col_Range (Col);
   begin
      if Game.Status_Value /= In_Progress
        or else not Is_In_Bounds (Row, Col)
        or else Game.Board (Board_Row, Board_Col).Flagged
        or else Game.Board (Board_Row, Board_Col).Revealed
      then
         return;
      end if;

      if not Game.Mines_Placed then
         Place_Mines (Game, Board_Row, Board_Col);
      end if;

      Reveal_Region (Game, Board_Row, Board_Col);
      Check_For_Win (Game);
   end Reveal;

   procedure Toggle_Flag (Game : in out Game_State; Row, Col : Positive) is
      Board_Row : constant Row_Range := Row_Range (Row);
      Board_Col : constant Col_Range := Col_Range (Col);
   begin
      if Game.Status_Value /= In_Progress
        or else not Is_In_Bounds (Row, Col)
        or else Game.Board (Board_Row, Board_Col).Revealed
      then
         return;
      end if;

      Game.Board (Board_Row, Board_Col).Flagged :=
        not Game.Board (Board_Row, Board_Col).Flagged;
   end Toggle_Flag;

   function Remaining_Mines (Game : Game_State) return Integer is
      Flag_Count : Natural := 0;
   begin
      for Row in Row_Range loop
         for Col in Col_Range loop
            if Game.Board (Row, Col).Flagged then
               Flag_Count := Flag_Count + 1;
            end if;
         end loop;
      end loop;

      return Integer (Mine_Count) - Integer (Flag_Count);
   end Remaining_Mines;

   function Cell_Symbol
     (Game : Game_State; Row : Row_Range; Col : Col_Range; Show_All : Boolean)
      return Character
   is
      Count : constant Natural := Game.Board (Row, Col).Neighbor_Mines;
   begin
      if Game.Board (Row, Col).Revealed then
         if Game.Board (Row, Col).Has_Mine then
            return '*';
         elsif Count = 0 then
            return ' ';
         else
            return Character'Val (Character'Pos ('0') + Count);
         end if;
      elsif Game.Board (Row, Col).Flagged then
         if Show_All and then not Game.Board (Row, Col).Has_Mine then
            return 'x';
         else
            return 'F';
         end if;
      elsif Show_All and then Game.Board (Row, Col).Has_Mine then
         return '*';
      else
         return '.';
      end if;
   end Cell_Symbol;

   function Label (Value : Positive) return String is
      Text : constant String := Trim (Integer'Image (Value), Left);
   begin
      if Text'Length = 1 then
         return " " & Text;
      else
         return Text;
      end if;
   end Label;

   function Render (Game : Game_State; Show_All : Boolean := False) return String is
      Result : Unbounded_String;
   begin
      --  Build the full board in memory first so the caller can print it
      --  with one Put call and avoid partial screen updates.
      Append
        (Result,
         "Blastfield - hidden charges: "
         & Trim (Integer'Image (Mine_Count), Left)
         & "  flagged: "
         & Trim (Integer'Image (Mine_Count - Remaining_Mines (Game)), Left)
         & ASCII.LF);

      Append (Result, "   ");
      for Col in Col_Range loop
         Append (Result, Label (Positive (Col)) & " ");
      end loop;
      Append (Result, ASCII.LF);

      for Row in Row_Range loop
         Append (Result, Label (Positive (Row)) & " ");
         for Col in Col_Range loop
            Append (Result, String'(1 => Cell_Symbol (Game, Row, Col, Show_All)));
            if Col < Col_Range'Last then
               Append (Result, "  ");
            end if;
         end loop;
         Append (Result, ASCII.LF);
      end loop;

      return To_String (Result);
   end Render;

begin
   Row_Random.Reset (Row_Generator);
   Col_Random.Reset (Col_Generator);
end Blastfield_Game;
