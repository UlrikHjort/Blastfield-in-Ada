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

package Blastfield_Game is
   Width : constant Positive := 9;
   Height : constant Positive := 9;
   Mine_Count : constant Positive := 10;

   type Status_Kind is (In_Progress, Won, Lost);
   type Game_State is private;

   procedure Reset (Game : out Game_State);
   procedure Reveal (Game : in out Game_State; Row, Col : Positive);
   procedure Toggle_Flag (Game : in out Game_State; Row, Col : Positive);

   function Status (Game : Game_State) return Status_Kind;
   function Render (Game : Game_State; Show_All : Boolean := False) return String;
   function Remaining_Mines (Game : Game_State) return Integer;
   function Is_In_Bounds (Row, Col : Integer) return Boolean;

private
   subtype Row_Range is Positive range 1 .. Height;
   subtype Col_Range is Positive range 1 .. Width;

   type Cell_State is record
      Has_Mine       : Boolean := False;
      Revealed       : Boolean := False;
      Flagged        : Boolean := False;
      Neighbor_Mines : Natural range 0 .. 8 := 0;
   end record;

   type Board_Array is array (Row_Range, Col_Range) of Cell_State;

   type Game_State is record
      Board               : Board_Array;
      Status_Value        : Status_Kind := In_Progress;
      Mines_Placed        : Boolean := False;
      Revealed_Safe_Cells : Natural := 0;
   end record;
end Blastfield_Game;
